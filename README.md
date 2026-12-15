# SOSD 검색

Windows x64에서 Visual Studio 2022 이상과 C++ 데스크톱 개발 도구 및 Windows SDK를 설치한다.
저장소를 내려받아 압축을 풀고 다음 중 하나를 실행한다.

- `Start_SOSD.cmd`: 정수를 입력하고 검색한다. 빈 줄을 입력하면 종료한다.
- `Start_SOSD_Demo.cmd`: 미리 정한 키를 검색하고 결과가 예상값과 일치하는지 확인한다.

실행 파일이 없는 첫 실행에는 Release/x64로 빌드한다. `windows\build.cmd` 또는
`windows/SOSD_Project.sln`을 열어 직접 빌드할 수도 있다. 테스트는 빌드 후 `windows\run-tests.cmd`로 실행한다.
검색 결과는 0부터 세는 첫 번째 위치 또는 `NOT_FOUND`다.

## 데이터 파일과 검색

저장소의 `data/demo_uint32`는 [원본 SOSD 파일](https://dataverse.harvard.edu/api/access/datafile/:persistentId?persistentId=doi:10.7910/DVN/JGVF9A/5YTV8K)의 첫 4,096개 키를 담았다.
파일 형식은 8바이트 원소 수와 정렬된 32비트 부호 없는 정수 키다.
압축을 해제한 전체 파일을 `data/books_200M_uint32`에 놓으면 실행 스크립트가 우선 사용한다.
제출용 1,000만 키 파일을 `data/books_10M_uint32`에 놓아 검색할 수도 있다.

```bat
windows\run-find.cmd 54
bin\Release\SOSD.exe find data\books_200M_uint32 54 4096
```

블록 크기를 생략하면 키 4,096개를 한 블록으로 사용한다.
x64 Native Tools Command Prompt에서 콘솔 프로그램만 수동으로 빌드할 수도 있다.

```bat
cl /utf-8 /std:c++17 /EHsc /O2 src\main.cpp src\BinarySearch.cpp src\BlockIndex.cpp src\SOSDReader.cpp /Fe:SOSD.exe
```

## 성능 측정

전체 데이터 파일을 배치한 뒤 다음 명령을 사용할 수 있다.

```bat
bin\Release\SOSD.exe bench data\books_200M_uint32 binary 1000
bin\Release\SOSD.exe bench data\books_200M_uint32 block 4096 1000
windows\run-full-benchmark.cmd
```

마지막 인수는 적중 질의와 미적중 질의 각각의 수다. 프로그램은 고정된 난수 시드로
같은 질의 목록을 만들고 실제 미적중 여부를 확인한다. 목록 생성과 정답 비교는 검색 시간에서 제외한다.
`total_ms`는 인덱스 구축, 적중 검색, 미적중 검색 시간의 합이다.
파일 캐시 조건을 맞추려면 먼저 각 명령으로 예열하고 실행 순서를 바꾸어 반복한다.

프로그램은 Windows Job Object로 프로세스의 커밋 메모리를 512,000,000바이트로 제한한다.
`peak_process_commit_bytes`는 실행 전체의 최대 커밋 메모리다.
`SOSD.exe <파일> <블록 크기>`는 한 프로세스에서 두 방법을 실행하므로 공통 피크를 출력한다.
방법별 메모리는 위의 별도 실행으로 비교한다.
