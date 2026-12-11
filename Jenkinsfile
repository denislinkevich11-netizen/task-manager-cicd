/*
 * Итоговый Declarative Pipeline лабораторной работы.
 *
 * Индивидуальное задание, вариант 7, часть 1:
 * ограничение минимального покрытия кода с помощью JaCoCo Check.
 *
 * Порог задаётся в переменной JACOCO_MIN_LINE_COVERAGE и передаётся:
 *   - в Maven при выполнении clean verify (проверка в фазе verify);
 *   - в отдельный этап Coverage Gate, который печатает метрики и
 *     повторно выполняет jacoco:check.
 *
 * Негативный сценарий: изменить порог на 0.99. Тогда clean verify
 * завершается ошибкой JaCoCo, и следующие этапы не выполняются.
 */
pipeline {
    agent {
        label 'windows-java21-agent'
    }

    options {
        timestamps()
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '20'))
        timeout(time: 30, unit: 'MINUTES')
    }

    environment {
        // Минимальное покрытие строк: 80 %.
        // Негативный сценарий: временно установить 0.99.
        JACOCO_MIN_LINE_COVERAGE = '0.80'
    }

    stages {
        stage('Checkout') {
            steps {
                echo 'Получение исходного кода из Git'
                checkout scm
            }
        }

        stage('Toolchain') {
            steps {
                echo 'Проверка Java'
                bat 'java -version'
                echo 'Проверка Maven'
                bat 'mvn -version'
                echo 'Проверка Git'
                bat 'git --version'
            }
        }

        stage('Build and Verify') {
            steps {
                echo 'Запуск полной проверки проекта и JaCoCo Check'
                bat "mvn -B -ntp clean verify -Djacoco.line.coverage=${env.JACOCO_MIN_LINE_COVERAGE}"
            }
        }

        stage('Coverage Gate') {
            steps {
                echo 'Печать метрик JaCoCo и явная проверка порога'
                bat "powershell -NoProfile -ExecutionPolicy Bypass -File ./scripts/check-coverage.ps1 -Minimum ${env.JACOCO_MIN_LINE_COVERAGE}"
                bat "mvn -B -ntp jacoco:check -Djacoco.line.coverage=${env.JACOCO_MIN_LINE_COVERAGE}"
            }
        }

        stage('Generate Reports') {
            steps {
                echo 'Формирование HTML-отчёта Surefire'
                bat 'mvn -B -ntp surefire-report:report-only'
                echo 'Формирование HTML-отчёта JaCoCo'
                bat 'mvn -B -ntp jacoco:report'
            }
        }
    }

    post {
        always {
            junit(
                allowEmptyResults: true,
                testResults: 'target/surefire-reports/TEST-*.xml,target/failsafe-reports/TEST-*.xml'
            )

            publishHTML(target: [
                allowMissing: true,
                alwaysLinkToLastBuild: true,
                keepAll: true,
                reportDir: 'target/site/jacoco',
                reportFiles: 'index.html',
                reportName: 'JaCoCo Coverage'
            ])

            archiveArtifacts(
                artifacts: 'target/surefire-reports/**,target/failsafe-reports/**,target/reports/**,target/site/**',
                allowEmptyArchive: true
            )
        }

        success {
            archiveArtifacts(
                artifacts: 'target/task-manager-cicd-1.0.0.jar',
                fingerprint: true
            )
        }

        failure {
            echo 'Pipeline завершился с ошибкой.'
            echo 'Необходимо изучить Console Output и отчёты.'
        }

        unstable {
            echo 'Pipeline имеет статус UNSTABLE.'
            echo 'Необходимо проверить результаты тестирования.'
        }
    }
}
