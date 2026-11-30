#!/usr/bin/env python3
"""Run a real, offline Gradle RED/GREEN resource check against Flutter's template.

This probe does not compile Android or claim APK success. The project properties
are the unmodified Flutter 3.44.9 Android template. Only GRADLE_USER_HOME differs.
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

CI = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(CI))
import toolchain

TEMPLATE_SHA256 = '0f82b18017fba6bb5ce3aa4b2d1a00c9382fc8aae7b1d9326e44b18abd66d80b'
TEMPLATE_URL = ('https://github.com/flutter/flutter/blob/3.44.9/'
                'packages/flutter_tools/templates/app/android.tmpl/gradle.properties.tmpl')
BUILD = r'''
import groovy.json.JsonOutput
import java.lang.management.ManagementFactory
tasks.register('verifyLumoResourceLimits') {
    doLast {
        def observed = [
            gradle_version: gradle.gradleVersion,
            java_version: System.getProperty('java.version'),
            max_heap_bytes: Runtime.getRuntime().maxMemory(),
            input_arguments: ManagementFactory.runtimeMXBean.inputArguments,
            workers_max: gradle.startParameter.maxWorkerCount,
            gradle_user_home: gradle.gradleUserHomeDir.absolutePath
        ]
        file(System.getenv('LUMO_GRADLE_RESOURCE_REPORT')).text = JsonOutput.prettyPrint(JsonOutput.toJson(observed)) + '\n'
        if (observed.max_heap_bytes != 4L * 1024 * 1024 * 1024 ||
            !observed.input_arguments.contains('-XX:MaxMetaspaceSize=1G') ||
            !observed.input_arguments.contains('-XX:ReservedCodeCacheSize=256m') ||
            observed.workers_max != 2) {
            throw new GradleException('LUMO_RESOURCE_LIMIT_MISMATCH')
        }
        println('LUMO_RESOURCE_LIMITS_PASS')
    }
}
'''


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--gradle', type=Path, required=True)
    parser.add_argument('--report-dir', type=Path, required=True)
    args = parser.parse_args()
    gradle = args.gradle.resolve(strict=True)
    fixture = CI / 'tests/fixtures/flutter-3.44.9-gradle.properties'
    template = fixture.read_bytes()
    if hashlib.sha256(template).hexdigest() != TEMPLATE_SHA256:
        raise RuntimeError('The exact Flutter 3.44.9 template fixture changed')
    args.report_dir.mkdir(parents=True, exist_ok=True)
    report = {'status': 'RUNNING', 'scope': 'Actual offline Gradle resource precedence; no Android build',
              'template_url': TEMPLATE_URL, 'template_sha256': TEMPLATE_SHA256, 'cases': []}
    with tempfile.TemporaryDirectory(prefix='lumo-gradle-resource-probe-') as directory:
        root = Path(directory)
        project = root / 'template-project'
        project.mkdir()
        (project / 'settings.gradle').write_text("rootProject.name = 'lumo-resource-contract'\n")
        (project / 'build.gradle').write_text(BUILD)
        properties = project / 'gradle.properties'
        properties.write_bytes(template)
        for case in ('original_template_red', 'ci_user_properties_green'):
            env = dict(os.environ)
            # This probe never accepts an external JVM/Gradle property override.
            for name in ('JAVA_TOOL_OPTIONS', 'JDK_JAVA_OPTIONS', '_JAVA_OPTIONS', 'GRADLE_OPTS', 'JAVA_OPTS'):
                env.pop(name, None)
            if case == 'original_template_red':
                env['GRADLE_USER_HOME'] = str(root / 'baseline-user-home')
            else:
                toolchain.configure_gradle_resources(root, env, root / 'proof')
            observed_path = root / (case + '.json')
            env['LUMO_GRADLE_RESOURCE_REPORT'] = str(observed_path)
            completed = subprocess.run([str(gradle), '--offline', '--no-daemon', '--console=plain',
                                        '-p', str(project), 'verifyLumoResourceLimits'], env=env,
                                       text=True, stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                       timeout=90)
            (args.report_dir / ('GRADLE-' + case + '.log')).write_text(completed.stdout)
            if not observed_path.is_file():
                raise RuntimeError('Gradle failed before executing the resource probe: ' + completed.stdout)
            observed = json.loads(observed_path.read_text())
            if observed['gradle_version'] != '9.1.0':
                raise RuntimeError('The exact existing Gradle 9.1.0 contract distribution is required')
            if case == 'original_template_red':
                if (completed.returncode == 0 or 'LUMO_RESOURCE_LIMIT_MISMATCH' not in completed.stdout
                        or observed['max_heap_bytes'] != 8 * 1024**3):
                    raise RuntimeError('The original template did not reproduce the intended 8 GiB mismatch')
            elif completed.returncode != 0 or 'LUMO_RESOURCE_LIMITS_PASS' not in completed.stdout:
                raise RuntimeError('The bounded CI user-home properties were not honored by actual Gradle')
            if properties.read_bytes() != template:
                raise RuntimeError('The probe modified the original Flutter project properties')
            report['cases'].append({'name': case, 'exit_code': completed.returncode,
                                    'observed': observed, 'project_template_unchanged': True})
    report['status'] = 'PASS'
    (args.report_dir / 'GRADLE-RESOURCE-PROBE.json').write_text(json.dumps(report, indent=2) + '\n')
    print(json.dumps(report, indent=2))


if __name__ == '__main__':
    main()
