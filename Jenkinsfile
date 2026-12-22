pipeline {
    agent any

    options {
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '10'))
    }

    triggers {
        pollSCM('H/2 * * * *')
    }

    environment {
        APP_NAME = 'shopcalc-193'
        REG_NO = 'FA23-BSE-193'
        APP_PORT = '8193'
        JAVA_HOME = '/usr/lib/jvm/java-17-amazon-corretto.x86_64'
        PATH = "${JAVA_HOME}/bin:${env.PATH}"
    }

    stages {

        stage('Build') {
            steps {
                echo 'Building ShopCalc application'
                echo 'Student: Usva Iqbal'
                echo 'Registration: FA23-BSE-193'

                sh '''
                    date
                    java -version
                    mvn -version
                    mvn -B clean compile
                '''
            }
        }

        stage('Test') {
            steps {
                echo 'Running Maven JUnit tests'

                sh 'mvn -B test'
            }

            post {
                always {
                    junit 'target/surefire-reports/*.xml'
                }
            }
        }

        stage('Package') {
            steps {
                echo 'Packaging application JAR'

                sh '''
                    mvn -B package -DskipTests
                    ls -lh target/*.jar
                '''

                archiveArtifacts(
                    artifacts: 'target/*.jar',
                    fingerprint: true
                )
            }
        }

        stage('Docker Build') {
            steps {
                echo 'Building Docker image'

                sh '''
                    docker build \
                      --label shopcalc.owner=shopcalc-193 \
                      -t "$APP_NAME:$BUILD_NUMBER" .

                    docker images "$APP_NAME"
                '''
            }
        }

        stage('Manual Approval') {
            steps {
                timeout(time: 10, unit: 'MINUTES') {
                    input(
                        message: "Deploy ShopCalc build ${env.BUILD_NUMBER} to port 8193?",
                        ok: 'Deploy Application'
                    )
                }
            }
        }

        stage('Deploy') {
            steps {
                echo 'Deploying ShopCalc container'

                sh '''
                    set -eu

                    BACKUP="$APP_NAME-backup-$BUILD_NUMBER"

                    if docker container inspect "$BACKUP" >/dev/null 2>&1; then
                        echo "Backup name already exists"
                        exit 1
                    fi

                    if docker container inspect "$APP_NAME" >/dev/null 2>&1; then
                        docker rename "$APP_NAME" "$BACKUP"
                        docker stop "$BACKUP"
                    fi

                    docker run -d \
                      --name "$APP_NAME" \
                      --label "shopcalc.build=$BUILD_NUMBER" \
                      -p "$APP_PORT:8080" \
                      -e REG_NO="$REG_NO" \
                      "$APP_NAME:$BUILD_NUMBER"

                    docker ps
                '''
            }
        }

        stage('Smoke Test') {
            steps {
                echo 'Testing deployed application'

                sh '''
                    set -eu

                    URL="http://localhost:$APP_PORT"

                    echo "Waiting for application startup"

                    READY=0

                    for i in $(seq 1 30); do
                        if curl -fsS --max-time 3 "$URL/health" | grep -qx OK; then
                            READY=1
                            break
                        fi
                        sleep 2
                    done

                    if [ "$READY" -ne 1 ]; then
                        echo "Application health check failed"
                        exit 1
                    fi

                    RESULT1=$(curl -fsS --max-time 10 "$URL/score?x=5")
                    RESULT2=$(curl -fsS --max-time 10 "$URL/score?x=10")

                    echo "Input 5: Expected 41, Actual $RESULT1"
                    echo "Input 10: Expected 71, Actual $RESULT2"

                    if [ "$RESULT1" != "41" ]; then
                        echo "First smoke test failed"
                        exit 1
                    fi

                    if [ "$RESULT2" != "71" ]; then
                        echo "Second smoke test failed"
                        exit 1
                    fi

                    echo "Both smoke tests passed"
                    echo "ShopCalc deployment verified"
                '''
            }
        }
    }

    post {
        success {
            echo '======================================'
            echo 'SHOPCALC PIPELINE SUCCESSFUL'
            echo 'Student: Usva Iqbal'
            echo 'Registration: FA23-BSE-193'
            echo "Build Number: ${env.BUILD_NUMBER}"
            echo 'Application deployed on port 8193'
            echo '======================================'

            sh '''
                BACKUP="$APP_NAME-backup-$BUILD_NUMBER"

                if docker container inspect "$BACKUP" >/dev/null 2>&1; then
                    docker rm "$BACKUP"
                fi
            '''
        }

        failure {
            echo 'SHOPCALC PIPELINE FAILED'
            echo 'Check the failed stage and console output.'
        }

        aborted {
            echo 'Pipeline aborted or approval timed out.'
        }

        unsuccessful {
            sh '''
                BACKUP="$APP_NAME-backup-$BUILD_NUMBER"

                if docker container inspect "$BACKUP" >/dev/null 2>&1; then
                    echo "Restoring previous container"

                    if docker container inspect "$APP_NAME" >/dev/null 2>&1; then
                        OWNER=$(docker inspect \
                          -f '{{index .Config.Labels "shopcalc.build"}}' \
                          "$APP_NAME")

                        if [ "$OWNER" = "$BUILD_NUMBER" ]; then
                            docker rm -f "$APP_NAME"
                        else
                            echo "Unexpected container. Recovery needs review."
                            exit 1
                        fi
                    fi

                    docker rename "$BACKUP" "$APP_NAME"
                    docker start "$APP_NAME"

                    echo "Previous container restored"
                fi
            '''
        }

        cleanup {
            echo 'Cleaning unused ShopCalc images'

            sh '''
                docker image prune -af \
                  --filter "label=shopcalc.owner=shopcalc-193"
            '''
        }
    }
}
