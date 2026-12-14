# 윈도우최적화

Windows 환경에서 부팅 속도와 메모리(RAM) 점유율에 영향을 주는 비-Windows 자동 실행 서비스, 시작 프로그램, 작업 스케줄러, 제어판 숨김 프로그램(`SystemComponent=1`) 및 잔여 레지스트리 항목을 점검하고 안전하게 정리하기 위한 PowerShell 유틸리티입니다.

## 주요 기능

- **시스템 상태 스냅샷 수집 (기본 읽기 전용):** 부팅 시 자동 실행 서비스, 시작 명령, 활성 비-Microsoft 예약 작업, 숨김 항목을 포함한 설치 프로그램 목록, 메모리 점유율을 조회해 클립보드에 복사합니다.
- **불필요 서비스 수동 전환:** 상시 대기할 필요가 없는 업데이터·런처·보안 모듈 런처 서비스를 `Manual`(수동)로 전환하고 중지합니다.
- **숨김 및 고아(Orphan) 제거 항목 식별:** 제어판(`appwiz.cpl`) 검색에서 보이지 않는 항목의 `SystemComponent` 및 `UninstallString` 상태를 확인하고, 제거 경로가 없는 유령 레지스트리 항목을 정리합니다.
- **핵심 시스템 서비스 보호:** Windows Defender, 오디오/GPU 기본 드라이버 및 이름 패턴이 유사한 시스템 서비스(`BTAGService`, `defragsvc`, `diagsvc` 등)를 보호 목록으로 분리합니다.

## 실행 순서 및 적용 흐름

```mermaid
flowchart TD
    A["1. 저장소 클론 및 폴더 이동<br/>git clone ... / cd windows-pc-optimizer"] --> B["2. 읽기 전용 스캔 실행<br/>.\Invoke-PcOptimizer.ps1 (결과 클립보드 복사)"]
    B --> C["3. AI 판독 및 대상 확정<br/>수동 전환 / 삭제 / 보호 항목 분류"]
    C --> D["4. 관리자 PowerShell에서 정리 적용<br/>.\Invoke-PcOptimizer.ps1 -Apply"]
    D --> E["5. 재부팅 및 재점검<br/>서비스·RAM 안정화 확인"]
```

## 실행 명령어 및 실전 사용법

### 1. 저장소 받기 및 폴더 이동

```powershell
git clone https://github.com/maroochee-code/windows-pc-optimizer.git
cd windows-pc-optimizer
```

### 2. 상태 점검 (읽기 전용, 클립보드 자동 복사)

```powershell
.\Invoke-PcOptimizer.ps1
```

### 3. AI 판독 및 정리 대상 확정

새 대화창에 아래 문장을 입력한 뒤, 클립보드에 복사된 스캔 결과를 `Ctrl + V`로 붙여넣어 불필요 서비스(`Manual` 전환), 보안 모듈·고아 레지스트리(삭제), 핵심·기본 시스템 서비스(보호)를 분류합니다. (Claude, ChatGPT 등 다른 AI에서도 이 `README.md` 기준을 프로젝트 지침이나 메모에 넣어 두고 스캔 결과를 붙여넣어 활용할 수 있습니다.)

```text
내 PC 상태 점검해 줘. 불필요한 서비스, 한국 보안 모듈, 찌꺼기 항목을 분류하고 정리 명령어 알려줘.
```

### 4. 선택적 정리 적용 (관리자 권한 PowerShell)

판독 결과로 대상 목록을 확인한 뒤 **관리자 권한 PowerShell**에서 `-Apply` 옵션으로 실행합니다.

```powershell
.\Invoke-PcOptimizer.ps1 -Apply
```

### 5. 재부팅 후 재점검

PC를 재부팅한 뒤 아래 명령어를 다시 실행해 서비스 상태와 메모리(RAM) 점유율이 안정화되었는지 확인합니다.

```powershell
.\Invoke-PcOptimizer.ps1
```

## 주의사항 및 알려진 이슈

- **Adobe Creative Cloud 제거 제약:** 개별 앱(예: After Effects, Photoshop 등)이 설치된 상태에서는 제어판에서 Creative Cloud 단독 삭제가 차단되거나 로그인 창이 호출될 수 있습니다. 일괄 정리가 필요한 경우 공식 **Adobe Creative Cloud Cleaner Tool** 사용을 권장합니다.
- **작업 관리자 시작 앱 표시:** 작업 관리자의 **시작 앱** 탭에서 이미 `사용 안 함`으로 설정한 항목도 레지스트리 조회(`Win32_StartupCommand`) 결과에는 목록으로 나타날 수 있으므로 작업 관리자 상태를 함께 확인하세요.
- **변경 전 백업 권장:** 서비스 상태 변경 및 레지스트리 삭제는 시스템 환경에 따라 영향을 줄 수 있으므로 적용 전 대상 목록을 반드시 확인하세요.

## 라이선스

본 저장소의 스크립트와 문서는 공개 참조 및 개인 환경 최적화 목적으로 자유롭게 수정·배포할 수 있습니다.
