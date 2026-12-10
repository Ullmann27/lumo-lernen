"""Wire the generated Android host while preserving its application identity."""
from pathlib import Path
import argparse
import hashlib
import os
import re
import shutil
import stat
import tempfile
import xml.etree.ElementTree as ET

ANDROID = 'http://schemas.android.com/apk/res/android'
TOOLS = 'http://schemas.android.com/tools'
ET.register_namespace('android', ANDROID)
ET.register_namespace('tools', TOOLS)
DISTRIBUTION_METADATA = 'dev.ullmann.lumo.DISTRIBUTION'
GRADLE_VERSION = '9.1.0'
GRADLE_DISTRIBUTION_SHA256 = {
    'all': 'b84e04fa845fecba48551f425957641074fcc00a88a84d2aae5808743b35fc85',
    'bin': 'a17ddd85a26b6a7f5ddb71ff8b05fc5104c0202c6e64782429790c933686c806',
}

SIGNING_START = '// BEGIN LUMO STABLE SIGNING'
SIGNING_END = '// END LUMO STABLE SIGNING'
SIGNING_BLOCK = '''// BEGIN LUMO STABLE SIGNING
// Resolve from android/app, independent of HOME or ANDROID_USER_HOME.
android {
    signingConfigs {
        getByName("debug") {
            storeFile = file("../../tools/lumo-debug.keystore")
            storePassword = "android"
            keyAlias = "androiddebugkey"
            keyPassword = "android"
        }
    }
    buildTypes {
        getByName("debug") {
            signingConfig = signingConfigs.getByName("debug")
        }
        getByName("release") {
            signingConfig = signingConfigs.getByName("debug")
        }
    }
}
// END LUMO STABLE SIGNING'''

PLAY_SIGNING_BLOCK = '''// BEGIN LUMO STABLE SIGNING
// Play upload credentials stay outside the repository and generated source.
android {
    signingConfigs {
        create("lumoPlay") {
            storeFile = file(requireNotNull(System.getenv("LUMO_PLAY_STORE_FILE")))
            storePassword = requireNotNull(System.getenv("LUMO_PLAY_STORE_PASSWORD"))
            keyAlias = requireNotNull(System.getenv("LUMO_PLAY_KEY_ALIAS"))
            keyPassword = requireNotNull(System.getenv("LUMO_PLAY_KEY_PASSWORD"))
        }
    }
    buildTypes {
        getByName("release") {
            signingConfig = signingConfigs.getByName("lumoPlay")
        }
    }
}
// END LUMO STABLE SIGNING'''

SAMSUNG_SIGNING_BLOCK = '''// BEGIN LUMO STABLE SIGNING
// Samsung release credentials stay outside the repository and generated source.
android {
    signingConfigs {
        create("lumoSamsung") {
            storeFile = file(requireNotNull(System.getenv("LUMO_SAMSUNG_STORE_FILE")))
            storePassword = requireNotNull(System.getenv("LUMO_SAMSUNG_STORE_PASSWORD"))
            keyAlias = requireNotNull(System.getenv("LUMO_SAMSUNG_KEY_ALIAS"))
            keyPassword = requireNotNull(System.getenv("LUMO_SAMSUNG_KEY_PASSWORD"))
        }
    }
    buildTypes {
        getByName("release") {
            signingConfig = signingConfigs.getByName("lumoSamsung")
        }
    }
}
// END LUMO STABLE SIGNING'''


DIRECT_SIGNING_BLOCK = SAMSUNG_SIGNING_BLOCK.replace('Samsung', 'Direct').replace('SAMSUNG', 'DIRECT')


def store_signing_profile(distribution: str) -> tuple[str, str]:
    if distribution == 'play':
        return 'LUMO_PLAY', 'Play upload'
    if distribution == 'samsung':
        return 'LUMO_SAMSUNG', 'Samsung release'
    if distribution == 'direct':
        return 'LUMO_DIRECT', 'Direct release'
    raise ValueError('Store distribution must be play, samsung or direct')


def validate_distribution(root: Path, distribution: str, side_by_side: bool):
    """Reject an incomplete store setup before changing the generated host."""
    if distribution not in ('family', 'play', 'samsung', 'direct'):
        raise ValueError('Distribution must be family, play, samsung or direct')
    if distribution == 'family':
        return
    label = {'play': 'Play', 'samsung': 'Samsung', 'direct': 'Direct'}[distribution]
    if side_by_side:
        raise ValueError(label + ' distribution cannot use the family preview package')
    if not (root / 'android/app/build.gradle.kts').is_file():
        raise ValueError(label + ' distribution requires the generated Kotlin Gradle host')
    gradle = (root / 'android/app/build.gradle.kts').read_text(encoding='utf-8')
    namespace = re.search(r'namespace\s*=\s*"([^"]+)"', gradle)
    if namespace is None or namespace.group(1) != 'dev.ullmann.lumo.lumo_lernen':
        raise ValueError(label + ' distribution requires the canonical Lumo application namespace')
    validate_store_signing(root, distribution)


def validate_play_signing(root: Path):
    validate_store_signing(root, 'play')


def validate_samsung_signing(root: Path):
    validate_store_signing(root, 'samsung')


def validate_store_signing(root: Path, distribution: str):
    """Validate external signing inputs before an Android scaffold is created."""
    prefix, label = store_signing_profile(distribution)
    required = tuple(prefix + suffix for suffix in
                     ('_STORE_FILE', '_STORE_PASSWORD', '_KEY_ALIAS', '_KEY_PASSWORD'))
    missing = [name for name in required if not os.environ.get(name)]
    if missing:
        raise ValueError(label + ' signing is missing: ' + ', '.join(missing))
    keystore = Path(os.environ[prefix + '_STORE_FILE'])
    if not keystore.is_absolute() or not keystore.is_file():
        raise ValueError(prefix + '_STORE_FILE must name an existing absolute file')
    if keystore.resolve().is_relative_to(root.resolve()):
        raise ValueError('The ' + label + ' keystore must be outside the repository')
    family_key = root / 'tools/lumo-debug.keystore'
    if os.environ[prefix + '_KEY_ALIAS'].lower() == 'androiddebugkey' or (
            family_key.is_file() and
            hashlib.sha256(keystore.read_bytes()).digest() ==
            hashlib.sha256(family_key.read_bytes()).digest()):
        raise ValueError('The public family test key cannot sign a ' + distribution + ' release')


def attr(name):
    return f'{{{ANDROID}}}{name}'


def pin_gradle_distribution(root: Path):
    """Keep the generated original wrapper and pin its complete binary archive.

    Flutter 3.44.9 generates Gradle 9.1.0-all. The APK build needs the identical
    Gradle runtime in -bin, without the extra sources and documentation. Both
    digests are published on the official gradle/gradle-distributions release.
    The wrapper itself performs the archive verification; no cache markers or
    simulated installations are created here.
    """
    root = root.resolve()
    path = root / 'android/gradle/wrapper/gradle-wrapper.properties'
    if not path.is_file():
        raise ValueError('The generated Gradle wrapper properties are missing')
    for part in (path, *path.parents):
        if part == root:
            break
        if part.is_symlink():
            raise ValueError('Generated Gradle wrapper must stay inside the host')
    original = path.read_bytes()
    text = original.decode('utf-8')
    lines = text.splitlines(keepends=True)
    values = {}
    indexes = {}
    for index, line in enumerate(lines):
        stripped = line.strip()
        if not stripped or stripped.startswith(('#', '!')):
            continue
        # This is Flutter's generated key=value format. Refuse escaped keys or
        # continuations that could hide a second Java-properties assignment.
        match = re.fullmatch(r'([A-Za-z][A-Za-z0-9._-]*)[ \t]*=[ \t]*(.*)', stripped)
        if match is None or stripped.endswith('\\'):
            raise ValueError('Unsupported generated Gradle wrapper property syntax')
        key, value = match.groups()
        if key in values:
            raise ValueError('Duplicate generated Gradle wrapper property: ' + key)
        values[key] = value
        indexes[key] = index
    if 'distributionUrl' not in values:
        raise ValueError('The generated Gradle distribution URL is missing')
    old_url = values['distributionUrl'].replace(r'\:', ':')
    prefix = f'https://services.gradle.org/distributions/gradle-{GRADLE_VERSION}-'
    expected_urls = {prefix + kind + '.zip': kind for kind in ('all', 'bin')}
    if old_url not in expected_urls:
        raise ValueError('Expected the official Gradle 9.1.0 all or bin distribution')
    old_kind = expected_urls[old_url]
    old_digest = values.get('distributionSha256Sum')
    if old_digest is not None and old_digest != GRADLE_DISTRIBUTION_SHA256[old_kind]:
        raise ValueError('Existing Gradle archive checksum contradicts its distribution')
    newline = '\r\n' if b'\r\n' in original else '\n'
    new_url = (prefix + 'bin.zip').replace(':', r'\:')
    lines[indexes['distributionUrl']] = 'distributionUrl=' + new_url + newline
    checksum_line = 'distributionSha256Sum=' + GRADLE_DISTRIBUTION_SHA256['bin'] + newline
    if 'distributionSha256Sum' in indexes:
        lines[indexes['distributionSha256Sum']] = checksum_line
    else:
        lines.insert(indexes['distributionUrl'] + 1, checksum_line)
    updated = ''.join(lines).encode('utf-8')
    if updated == original:
        return
    temporary = None
    try:
        with tempfile.NamedTemporaryFile(dir=path.parent, prefix='.lumo-gradle-',
                                         delete=False) as output:
            temporary = Path(output.name)
            os.fchmod(output.fileno(), stat.S_IMODE(path.stat().st_mode))
            output.write(updated)
            output.flush()
            os.fsync(output.fileno())
        os.replace(temporary, path)
    finally:
        if temporary is not None:
            temporary.unlink(missing_ok=True)


def prepare(root: Path, keystore_directory: Path, side_by_side: bool = False,
            distribution: str = 'family'):
    validate_distribution(root, distribution, side_by_side)
    pin_gradle_distribution(root)
    main = root / 'android/app/src/main'
    manifest = main / 'AndroidManifest.xml'
    tree = ET.parse(manifest)
    doc = tree.getroot()
    for tag in ('uses-permission', 'uses-permission-sdk-23'):
        entries = [e for e in doc.findall(tag)
                   if e.get(attr('name')) == 'android.permission.REQUEST_INSTALL_PACKAGES']
        if distribution == 'family' and tag == 'uses-permission-sdk-23':
            for entry in entries:
                doc.remove(entry)
            continue
        entry = entries[0] if entries else ET.SubElement(doc, tag)
        for duplicate in entries[1:]:
            doc.remove(duplicate)
        entry.attrib.clear()
        entry.set(attr('name'), 'android.permission.REQUEST_INSTALL_PACKAGES')
        if distribution in ('play', 'samsung', 'direct'):
            # Remove dependency declarations during manifest merging as well.
            entry.set(f'{{{TOOLS}}}node', 'remove')
    permissions = ['INTERNET', 'CAMERA', 'RECORD_AUDIO']
    if distribution == 'family':
        permissions.append('REQUEST_INSTALL_PACKAGES')
    for permission in permissions:
        name = f'android.permission.{permission}'
        if not any(e.get(attr('name')) == name for e in doc.findall('uses-permission')):
            ET.SubElement(doc, 'uses-permission', {attr('name'): name})
    if not any(e.get(attr('name')) == 'android.hardware.camera' for e in doc.findall('uses-feature')):
        ET.SubElement(doc, 'uses-feature', {attr('name'): 'android.hardware.camera', attr('required'): 'false'})
    application = doc.find('application')
    if application is None:
        raise ValueError('Android application node missing')
    channel = next((e for e in application.findall('meta-data')
                    if e.get(attr('name')) == DISTRIBUTION_METADATA), None)
    if channel is None:
        channel = ET.SubElement(application, 'meta-data', {attr('name'): DISTRIBUTION_METADATA})
    channel.set(attr('value'), distribution)
    application.set(attr('label'), 'Lumo Lernen Neu' if side_by_side else 'Lumo Lernen')
    activity = next((e for e in application.findall('activity') if (e.get(attr('name')) or '').endswith('MainActivity')), None)
    if activity is None:
        raise ValueError('MainActivity declaration missing')
    if not any(e.get(attr('scheme')) == 'lumolernen' for e in activity.findall('intent-filter/data')):
        intent = ET.SubElement(activity, 'intent-filter')
        ET.SubElement(intent, 'action', {attr('name'): 'android.intent.action.VIEW'})
        for category in ('DEFAULT', 'BROWSABLE'):
            ET.SubElement(intent, 'category', {attr('name'): f'android.intent.category.{category}'})
        ET.SubElement(intent, 'data', {attr('scheme'): 'lumolernen'})
    # Lumo Kart Geister-Duell: Eine „Lumo-Geist“-Datei lässt sich mit Lumo öffnen oder an
    # Lumo teilen. Keine Berechtigung; der Host nimmt nur kleine Dateien mit Kennung „LGST“.
    for action in ('VIEW', 'SEND'):
        if not any(e.get(attr('mimeType')) == 'application/vnd.lumo.geist'
                   and any(a.get(attr('name')) == f'android.intent.action.{action}' for a in f.findall('action'))
                   for f in activity.findall('intent-filter') for e in f.findall('data')):
            intent = ET.SubElement(activity, 'intent-filter')
            ET.SubElement(intent, 'action', {attr('name'): f'android.intent.action.{action}'})
            ET.SubElement(intent, 'category', {attr('name'): 'android.intent.category.DEFAULT'})
            for mime in ('application/vnd.lumo.geist', 'application/octet-stream'):
                ET.SubElement(intent, 'data', {attr('mimeType'): mime})
    queries = doc.find('queries')
    if queries is None:
        queries = ET.SubElement(doc, 'queries')
    for intent in list(queries.findall('intent')):
        if any(e.get(attr('name')) == 'android.intent.action.TTS_SERVICE'
               for e in intent.findall('action')):
            queries.remove(intent)
    if not any(e.get(attr('name')) == 'android.speech.RecognitionService' for e in queries.findall('intent/action')):
        intent = ET.SubElement(queries, 'intent')
        ET.SubElement(intent, 'action', {attr('name'): 'android.speech.RecognitionService'})
    if not any(e.get(attr('name')) == 'dev.ullmann.lumo3d' for e in queries.findall('package')):
        ET.SubElement(queries, 'package', {attr('name'): 'dev.ullmann.lumo3d'})
    if not any(e.get(attr('name')) == 'io.flutter.embedding.android.EnableImpeller' for e in application.findall('meta-data')):
        ET.SubElement(application, 'meta-data', {attr('name'): 'io.flutter.embedding.android.EnableImpeller', attr('value'): 'true'})
    if not any(e.get(attr('name')) == 'androidx.core.content.FileProvider' for e in application.findall('provider')):
        provider = ET.SubElement(application, 'provider', {
            attr('name'): 'androidx.core.content.FileProvider',
            attr('authorities'): '${applicationId}.fileprovider',
            attr('exported'): 'false', attr('grantUriPermissions'): 'true',
        })
        ET.SubElement(provider, 'meta-data', {
            attr('name'): 'android.support.FILE_PROVIDER_PATHS',
            attr('resource'): '@xml/lumo_file_paths',
        })
    ET.indent(tree)
    tree.write(manifest, encoding='utf-8', xml_declaration=True)
    xml = main / 'res/xml'
    xml.mkdir(parents=True, exist_ok=True)
    shutil.copyfile(root / 'tools/auto_install/lumo_file_paths.xml', xml / 'lumo_file_paths.xml')

    # flutter create --org dev.ullmann.lumo erzeugt dev.ullmann.lumo.lumo_lernen.
    # Die alte CI schrieb eine zweite Activity ins falsche Elternverzeichnis.
    gradle = next(p for p in (root / 'android/app/build.gradle.kts', root / 'android/app/build.gradle') if p.exists())
    gradle_text = gradle.read_text(encoding='utf-8')
    match = re.search(r'namespace\s*(?:=\s*)?[\"\x27]([^\"\x27]+)', gradle_text)
    if not match:
        raise ValueError('Android namespace missing; application identity must be preserved')
    namespace = match.group(1)
    application_id = namespace + ('.coachpreview' if side_by_side else '.direct' if distribution == 'direct' else '')
    gradle_text, count = re.subn(
        r'(\bapplicationId\s*(?:=\s*)?)([\"\x27])[^\"\x27]+\2',
        lambda match: f'{match.group(1)}{match.group(2)}{application_id}{match.group(2)}',
        gradle_text,
    )
    if count != 1:
        raise ValueError('Expected exactly one literal applicationId in the generated Android host')
    signing_block = {'family': SIGNING_BLOCK, 'play': PLAY_SIGNING_BLOCK,
                     'samsung': SAMSUNG_SIGNING_BLOCK,
                     'direct': DIRECT_SIGNING_BLOCK}[distribution]
    if SIGNING_START in gradle_text or SIGNING_END in gradle_text:
        if gradle_text.count(SIGNING_START) != 1 or gradle_text.count(SIGNING_END) != 1:
            raise ValueError('Stable signing block markers are invalid')
        gradle_text, count = re.subn(
            re.escape(SIGNING_START) + r'.*?' + re.escape(SIGNING_END),
            lambda _: signing_block,
            gradle_text,
            flags=re.DOTALL,
        )
        if count != 1:
            raise ValueError('Stable signing block markers are out of order')
    else:
        gradle_text = gradle_text.rstrip() + '\n\n' + signing_block + '\n'
    gradle.write_text(gradle_text, encoding='utf-8')
    target = main / 'kotlin' / Path(*namespace.split('.')) / 'MainActivity.kt'
    target.parent.mkdir(parents=True, exist_ok=True)
    template = (root / 'tools/auto_install/MainActivity.kt').read_text()
    if 'LumoLocalRecognition(' in template and not (
            root / 'tools/auto_install/LumoLocalRecognition.kt').is_file():
        raise ValueError('The local-only speech recognizer template is required by this Android host')
    target.write_text(re.sub(r'^package [^\n]+', f'package {namespace}', template, count=1))
    for filename, language in (
        ('LumoOfflineSpeechEngine.java', 'java'),
        ('LumoOfflineSpeechBridge.kt', 'kotlin'),
        ('LumoLocalRecognition.kt', 'kotlin'),
        ('LumoLearningSpeech.kt', 'kotlin'),
        ('LumoLearningConversation.kt', 'kotlin'),
        ('LumoLearningDialogLogic.java', 'java'),
        ('LumoSpeechEnvelope.kt', 'kotlin'),
        ('KartGhostRules.kt', 'kotlin'),
        ('KartFriendsBridge.kt', 'kotlin'),
        ('LumoBackupTransaction.java', 'java'),
        ('LumoLocalBackupBridge.kt', 'kotlin'),
    ):
        source = root / 'tools/auto_install' / filename
        if source.is_file():
            destination = main / language / Path(*namespace.split('.')) / filename
            destination.parent.mkdir(parents=True, exist_ok=True)
            content = source.read_text(encoding='utf-8')
            replacement = f'package {namespace}' + (';' if language == 'java' else '')
            destination.write_text(
                re.sub(r'^package [^\n]+', replacement, content, count=1),
                encoding='utf-8',
            )

    # Lumo uses Latin OCR only. The plugin also references optional compileOnly
    # language APIs; suppress only those missing classes during release R8.
    proguard = root / 'android/app/proguard-rules.pro'
    existing = proguard.read_text(encoding='utf-8') if proguard.exists() else ''
    existing_rules = {line.split('#', 1)[0].strip() for line in existing.splitlines()}
    missing_rules = [
        f'-dontwarn com.google.mlkit.vision.text.{language}.**'
        for language in ('chinese', 'devanagari', 'japanese', 'korean')
        if f'-dontwarn com.google.mlkit.vision.text.{language}.**' not in existing_rules
    ]
    if missing_rules:
        with proguard.open('a', encoding='utf-8') as output:
            if existing and not existing.endswith('\n'):
                output.write('\n')
            output.write('# Optional non-Latin MLKit OCR APIs (Lumo uses Latin only).\n')
            output.write('\n'.join(missing_rules) + '\n')

    # The side-by-side signing block already references the original key in place.
    # Do not copy it into a user-level Android debug keystore for a preview build.
    if distribution == 'family' and not side_by_side:
        keystore_directory.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(root / 'tools/lumo-debug.keystore', keystore_directory / 'debug.keystore')
    print(f'Android host prepared: {namespace}; distribution={distribution}; 3D bridge connected')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--side-by-side', action='store_true', help='Build Lumo Lernen Neu beside the existing app')
    parser.add_argument('--distribution', choices=('family', 'play', 'samsung', 'direct'), default='family',
                        help='Store channels disable APK self-updates and require their own external signing')
    args = parser.parse_args()
    prepare(Path(__file__).resolve().parent.parent, Path(os.environ['HOME']) / '.android',
            side_by_side=args.side_by_side, distribution=args.distribution)
