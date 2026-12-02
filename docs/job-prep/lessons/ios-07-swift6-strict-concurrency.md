# 🌀 ios-07 — Swift 6 strict concurrency · Sendable (데이터 레이스 안전성)

> **왜 지금 이걸 하나:** 2026-12-02 시장 재조사(`MARKET-2026.md`)에서 **iOS 면접 신규 평가 기준**으로 진입한 게 확인됐다.
> *"Swift 6에서 data race를 어떻게 막나?"* → **actor · main-actor isolation** 이 나와야 한다.
> 기존 레슨(`arch-a2` 계층 격리 · `ios-03` Rx→async)은 **async/await 까지**였고 **Swift 6 안전성 모델은 미커버**였다.
>
> **출처 등급:** ✅ = Swift Evolution 1차 출처(SE-0306/SE-0414) · 🟡 = 블로그·커뮤니티(검증 필요)

---

## 0. 한 줄 요약 (면접 오프닝)

> **"Swift 5의 동시성은 *규율*이었고, Swift 6은 *컴파일러가 강제하는 타입 시스템*입니다.
> 데이터 레이스를 런타임 버그에서 컴파일 에러로 끌어올린 게 본질입니다."**

---

## 1. 무엇이 바뀌었나 — 경고 → 에러

```
Swift 5 + strict concurrency        Swift 6
──────────────────────────────────────────────────────────
isolation 위반      →  ⚠️ 경고        →  ❌ 컴파일 에러
Sendable 위반       →  ⚠️ 경고        →  ❌ 컴파일 에러
데이터 레이스        →  🐛 런타임 크래시 →  ❌ 컴파일 타임에 차단
```

**마이그레이션 단계 (🟡 블로그 다수 일치):**
```
complete 로 한 번에 켜지 말 것 ⛔
  targeted  →  Sendable 만 검사
  complete  →  Sendable + actor isolation 전부 검사
```
수정 순서: **전역 상태 → Sendable 타입 → actor isolation → 프로토콜 준수 → 의존성**

> ⭐ **면접 포인트:** *"한 번에 complete 켜면 경고 수천 개가 쏟아져 팀이 포기한다.
> targeted 로 시작해 모듈 단위로 올린다"* — 이게 「전환 서사」(`arch-a5` Strangler Fig 와 같은 구조).

---

## 2. `Sendable` — 격리 경계를 넘어도 안전하다는 증명서

### 개념 그림

```
   actor A                 isolation boundary              actor B
┌──────────────┐                  ║                   ┌──────────────┐
│  state       │   ──  value  ──▶ ║ ──────────────▶   │  state       │
│              │                  ║                   │              │
└──────────────┘                  ║                   └──────────────┘
                                  ║
                 이 선을 넘는 모든 타입은 Sendable 이어야 한다.
                 왜? 양쪽에서 동시에 만질 수 있으니까.
```

### 뭐가 Sendable 인가

```swift
// ✅ 자동 Sendable — 값 타입 + 모든 프로퍼티가 Sendable
struct TripSummary: Sendable {
    let id: String
    let distanceMeters: Double
}

// ✅ 불변 final class
final class Config: Sendable {
    let baseURL: URL          // let 만 있고 전부 Sendable
}

// ❌ var 가 있는 class — 동시 변경 가능
final class Counter {         // Sendable 불가
    var count = 0
}

// ✅ 동기화를 직접 보장할 때 — 최후의 수단
final class Cache: @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [String: Data] = [:]
    // lock 으로 보호한다고 "내가 보증"하는 것. 컴파일러는 검사 안 함
}
```

> ⚠️ **`@unchecked Sendable` 를 먼저 꺼내지 마라** (🟡 가이드 다수 경고).
> 이건 **컴파일러 검사를 끄는 것**이지 안전해지는 게 아니다.
> 면접에서 *"경고 나서 @unchecked 붙였습니다"* = **레드플래그**.
> 정답 순서: ① 값 타입으로 바꾼다 ② actor 로 감싼다 ③ 정말 필요하면 lock + @unchecked + **주석으로 불변식 명시**

### 🔬 Region-based isolation (SE-0414, ✅ 1차 출처)
Swift 6은 "이 값이 한 지역(region)에서만 쓰인다"는 걸 컴파일러가 추적한다.
→ **Sendable 아닌 값도 소유권이 명확히 넘어가면(transfer) 통과**한다.
→ 덕분에 Swift 5 시절보다 불필요한 `@unchecked` 가 줄었다.

---

## 3. actor — 상태를 가진 것의 기본값

```swift
actor IdempotencyStore {
    private var keys: [String: UUID] = [:]      // 외부에서 직접 못 만짐

    func key(for orderID: String) -> UUID {
        if let existing = keys[orderID] { return existing }
        let new = UUID()
        keys[orderID] = new
        return new
    }
}

// 호출부 — 반드시 await (격리 경계를 넘으니까)
let store = IdempotencyStore()
let key = await store.key(for: orderID)
```

> 🚗 **도메인 연결:** 이건 `sd-m2-payment-deep` 의 **멱등키 3규칙**을 Swift 로 착지시킨 것이다.
> *"재시도 루프 **밖**에서 키 생성"* 이 actor 로 구현되면 **동시 재시도에도 키가 하나**로 보장된다.

### 🔴 actor 재진입(reentrancy) — 면접 단골, 가장 많이 틀린다 (SE-0306, ✅ 1차 출처)

```swift
actor VehicleController {
    private var isUnlocking = false

    func unlock() async throws {
        guard !isUnlocking else { return }
        isUnlocking = true
        //                      ⚠️ 여기서 중단(suspend)
        try await api.sendUnlock()      // ← 이 await 동안 actor 가 "열린다"
        //                      ⚠️ 재개됐을 때 isUnlocking 이 그대로라는 보장 없음
        isUnlocking = false
    }
}
```

```
    Task 1              actor                Task 2
      │                   │                     │
  unlock() ──────────────▶│                     │
      │   isUnlocking=true│                     │
      │   await api ──────┤ ← 중단! actor 양보   │
      │                   │◀──────────── unlock()│   Task2 가 들어온다
      │                   │  isUnlocking == true │
      │                   │  → guard 로 막힘 (운좋게)
      │                   │                     │
      │◀──── 재개 ────────┤                     │
      │  isUnlocking=false│                     │
```

> ⭐⭐ **핵심 문장 (이것만 외워도 된다):**
> **"actor 는 상호배제를 보장하지만 *원자성*은 보장하지 않는다.
> `await` 하나하나가 다른 Task 에게 문을 열어준다."**
>
> **원칙: `await` 이후에 상태가 그대로일 거라고 가정하지 마라. 다시 읽어라.**

**해법 이름 3종:**
| 해법 | 언제 |
|------|------|
| **await 이후 재검증** | 상태를 다시 읽고 조건 재확인 |
| **진행 중 Task 보관** (single-flight) | 같은 작업 중복 방지 — `inFlight: Task?` |
| **상태 머신** | 「유휴/진행중/완료」를 enum 으로 — 중간 상태를 타입이 표현 |

> 🔬 **실무 연결:** `arch-a7` 의 **토큰 갱신 single-flight** 가 정확히 이 패턴이다.
> *"시간 게이트(1초) ❌ → actor + inFlight Task ✅"*

---

## 4. `@MainActor` — UI 격리

```swift
@MainActor
final class TripViewModel: ObservableObject {
    @Published private(set) var fare: FareDisplay = .estimating

    func refresh() async {
        let raw = await repository.fetchFare()   // Domain 은 nonisolated
        fare = .confirmed(raw)                   // 돌아오면 자동으로 메인
    }
}
```

### 🔴 함정 ① — Task 의 isolation 상속 (🟡 블로그 + Swift Forums)

```swift
@MainActor
func onTapUnlock() {
    Task {                    // ✅ 메인 액터 상속 — UI 건드려도 안전
        await vm.unlock()
        label.text = "완료"    // hop 없이 가능
    }

    Task.detached {           // ❌ 절대 상속 안 함
        label.text = "완료"    // 컴파일 에러 (또는 런타임 크래시)
    }
}
```

> **규칙:** `Task {}` 는 **호출자의 isolation 을 상속**한다. `Task.detached` 는 **절대 상속 안 한다**.
> nonisolated 함수에서 만든 `Task` 는 메인 액터 상태를 못 만진다 → 컴파일 에러.

### 🔴 함정 ② — `assumeIsolated` 는 거짓말하면 즉시 크래시

```swift
MainActor.assumeIsolated {
    label.text = "완료"      // 실제로 메인이 아니면 → 💥 즉시 크래시
}
```
> 이건 *"내가 보증한다"* 선언이다. 델리게이트 콜백처럼 **스레드가 불확실한 곳**에 쓰면 사고.
> 런타임 심볼 `_swift_task_checkIsolated` 가 뜨면 이 계열 (🟡).

### 🔴 함정 ③ — 클래스 전체 @MainActor 의 비용
`arch-a2` 의 **「@MainActor 남발 2축」** 과 직결:
```
① 성능   — API·디코딩·로직이 메인 점유 → 프레임 드랍
② 순수성 — Domain 이 UI 런타임에 결합 → 테스트·재사용 불가
⭐ "경고가 사라졌다" = 해결이 아니라 은폐
```
**처방:** 클래스 전체가 아니라 **그 메서드만 `nonisolated`** 로 떼어낸다.

### 🆕 Swift 6.2 — 모듈 단위 기본 격리 (🟡 확인 필요)
모듈 기본값을 메인 액터로 두고, **백그라운드로 갈 코드가 명시적으로 빠져나오는**(`@concurrent`·`nonisolated`) 방향.
> 면접에서 언급 시 *"6.2에서 이런 방향이 추가된 걸로 압니다, 확인이 필요합니다"* 로 안전하게.

---

## 5. 🎤 면접 3층 답변 템플릿

**Q. "Swift 6에서 데이터 레이스를 어떻게 막나요?"**

```
① 도메인 원리
   데이터 레이스 = 둘 이상이 같은 메모리를 동시에, 최소 하나가 쓰기.
   Swift 6은 이걸 런타임 버그가 아니라 타입 시스템 문제로 재정의했습니다.

② Swift 구현
   - 격리 경계를 넘는 값은 Sendable 이어야 한다 (값 타입이 기본 해법)
   - 변경 가능한 상태는 actor 안에 가둔다
   - UI 는 @MainActor 로 격리한다
   - Swift 6은 region-based isolation(SE-0414)으로 소유권이 넘어가는 경우를 허용한다

③ iOS 함정
   - actor 는 상호배제는 되지만 원자성은 아니다 → await 이후 상태 재검증
   - Task {} 는 isolation 을 상속하지만 Task.detached 는 안 한다
   - assumeIsolated 는 틀리면 즉시 크래시
   - @MainActor 를 클래스 전체에 바르면 경고는 사라지고 문제는 런타임 성능으로 이동
```

### 압박 질문 방어

| 압박 | 방어 라인 |
|------|----------|
| *"그냥 @unchecked Sendable 붙이면 되지 않나요?"* | "컴파일러 검사를 끄는 것이지 안전해지는 게 아닙니다. 값 타입화 → actor 격리 순으로 가고, lock 으로 직접 보장할 때만 **불변식을 주석으로 남기고** 씁니다." |
| *"actor 쓰면 느려지지 않나요?"* | "맞습니다. 격리 경계마다 suspension 이 생깁니다. 그래서 **상태를 가진 것만** actor 로 하고, 순수 계산은 nonisolated 로 둡니다. 비용을 줄이는 쪽은 경계를 적게 긋는 겁니다." |
| *"기존 앱을 전부 바꿔야 하나요?"* | "아니요. targeted 로 시작해 모듈 단위로 올립니다. Rx→async 전환과 같은 Strangler Fig 구조입니다. 한 번에 complete 켜면 경고가 수천 개라 팀이 포기합니다." |
| *"RxSwift 쓰고 있는데요?"* | "공존합니다. 일회성 요청(Single)부터 async 로 바꾸고, 복잡한 스트림 조합은 Rx 에 남깁니다. 경계는 Repository 층입니다." |

### 🚩 레드플래그 (이렇게 답하면 떨어진다)
```
❌ "경고 나와서 @unchecked Sendable 붙였습니다"       → 은폐
❌ "다 @MainActor 로 했더니 경고가 사라졌어요"          → 문제를 런타임으로 이동
❌ "actor 쓰면 동시성 문제 끝납니다"                   → 재진입을 모름
❌ "Swift 6은 async/await 가 추가된 버전"              → 안전성 모델을 모름
```

---

## 6. 🔗 연결

- `arch-a2-concurrency-layers` — 계층별 격리 3원칙 (이 레슨의 상위 설계)
- `arch-a5-rx-to-concurrency-migration` — Strangler Fig (마이그레이션 서사)
- `arch-a7-network-layer-deep` — 토큰 갱신 single-flight (재진입 해법 실사례)
- `ios-06-domain-to-swift-landing` — 3층 착지 템플릿
- `sd-m2-payment-deep` — 멱등키 (actor 구현 대상)
- `ios-03-rx-to-concurrency` — disposeBag → 구조적 취소

## 7. 출처

**✅ 1차 출처 (단정 가능)**
- [SE-0306 Actors (재진입)](https://github.com/apple/swift-evolution/blob/main/proposals/0306-actors.md)
- SE-0414 Region-based isolation

**🟡 블로그·커뮤니티 (방향성 — 인용 시 "확인 필요" 표기)**
- [Swift Forums — Task closure isolation 상속](https://forums.swift.org/t/why-is-a-task-closure-defined-in-an-actors-method-nonisolated/84967)
- [How to avoid Swift 6 concurrency crashes](https://onmyway133.com/posts/how-to-avoid-swift-6-concurrency-crashes/)
- [Task actor inheritance](https://tomo.codes/blog/swift-task-actor-inheritance/)
- [Swift 6 Strict Concurrency Migration Playbook](https://medium.com/@gauravharkhani01/swift-6-strict-concurrency-the-production-migration-playbook-nobody-gave-you-6d59c43f6c0a)
- [staged migration plan](https://vburojevic.dev/blog/swift6-strict-concurrency-migration/)
- [4 Migration Mistakes](https://dev.to/mrugeshtank/swift-6-strict-concurrency-4-migration-mistakes-and-how-to-fix-them-50ij)
