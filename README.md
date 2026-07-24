# Commerce API

기능 개발 전 품질 검증과 CI 자동화를 위한 최소 Spring Boot API 베이스입니다.

## 기술 구성

- Java 21
- Spring Boot 4
- Gradle Wrapper
- JUnit 5 + MockMvc
- JaCoCo (라인 커버리지 80% 이상)
- SonarQube
- Trivy
- Jenkins Pipeline
- EC2 + systemd

## 로컬 실행

```bash
./gradlew bootRun
```

상태 확인:

```bash
curl http://localhost:8080/api/v1/health
```

응답:

```json
{"status":"UP"}
```

테스트, 커버리지 검증, 빌드:

```bash
./gradlew clean check bootJar
```

커버리지 HTML 보고서는
`build/reports/jacoco/test/html/index.html`에 생성됩니다.

## Jenkins 준비 사항

Jenkins Agent에는 Java 21, Trivy, SSH 및 SCP가 필요합니다. Agent에는
`java21` 라벨을 지정합니다.

다음 Jenkins 플러그인을 설치합니다.

- Pipeline
- Git
- JUnit
- SonarQube Scanner for Jenkins
- SSH Agent
- Workspace Cleanup

`Manage Jenkins > System > SonarQube servers`에서 서버 이름을
`SonarQube`로 등록하고 토큰 Credential을 연결합니다. SonarQube에는 Jenkins의
`<JENKINS_URL>/sonarqube-webhook/` 주소를 Webhook으로 등록해야 Quality Gate 단계가
완료됩니다.

GitHub 저장소를 Multibranch Pipeline 또는 Pipeline from SCM으로 연결하면
`Jenkinsfile`이 다음을 자동 수행합니다.

1. 단위 테스트, 커버리지 기준 검증, 애플리케이션 빌드
2. SonarQube 정적 분석 및 Quality Gate 확인
3. Trivy 파일시스템 취약점 검사
4. `main` 브랜치의 실행 JAR를 EC2에 배포
5. EC2의 `commerce-api` systemd 서비스 재시작 및 상태 확인

Trivy는 수정 가능한 HIGH 또는 CRITICAL 취약점을 발견하면 파이프라인을
실패시킵니다.

## EC2 준비 사항

EC2에는 Java 21을 설치하고 애플리케이션 전용 사용자를 생성합니다.

```bash
sudo useradd --system --home /opt/commerce-api --shell /sbin/nologin commerce-api
sudo mkdir -p /opt/commerce-api
sudo chown commerce-api:commerce-api /opt/commerce-api
java -version
```

Jenkins에는 다음 Credential을 등록합니다.

- `ec2-host`: EC2 Public DNS 또는 Private IP를 담은 Secret text
- `ec2-ssh-key`: EC2 접속용 SSH private key

기본 SSH 사용자는 Amazon Linux 기준 `ec2-user`입니다. Ubuntu라면 Jenkins
환경 변수 `EC2_USER=ubuntu`를 설정합니다.

배포 스크립트는 `/opt/commerce-api/commerce-api.jar`에 JAR를 설치하고
`deploy/commerce-api.service`를 `/etc/systemd/system`에 등록합니다. 따라서
EC2 SSH 사용자는 해당 `install` 및 `systemctl` 명령을 비밀번호 없이 `sudo`
실행할 수 있어야 합니다.

애플리케이션은 기본적으로 8080 포트를 사용합니다. EC2 Security Group에서
필요한 접근 경로만 허용하거나, 운영 환경에서는 Nginx/ALB를 앞단에 두십시오.
