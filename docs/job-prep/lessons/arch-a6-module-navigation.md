# arch-a6 · 모듈 간 네비게이션 (Coordinator · 딥링크 · 테스트)

> **왜 이 카드:** 모듈화를 하면 반드시 부딪히는 벽이 **"A 모듈에서 B 모듈 화면으로 어떻게 가나"** 다.
> A1(모듈화 서사)·A2(계층 격리)·A3(DI)를 다 답해도 **여기서 막히면 "모듈화를 해본 게 아니라 나눠만 봤다"** 로 읽힌다.
>
> **적용:** 어제 도입한 Swift 착지 규약(3층) — ① 도메인 원리 → ② Swift 구현(실제 타입) → ③ iOS 함정
>
> ⛔ 회사 코드 식별자 없음. 표준 API + 일반 패턴만.

---

## 🧭 이 카드가 답하는 질문 5개

```
① 모듈을 나눴는데 화면 이동은 어떻게 하나?          → L1 문제의 정체
② Coordinator 가 정확히 뭘 해결하나?               → L2
③ 딥링크가 왜 네비게이션 설계를 결정하나?           → L3  ⭐ 여기가 실무 핵심
④ 네비 상태를 어디에 두나? (그리고 왜 어려운가)     → L4
⑤ 네비게이션을 테스트할 수 있나?                   → L5
```

---

## L1 · 문제의 정체 — 모듈화가 만든 벽

### 도메인 원리

모듈을 나누는 목적은 **의존성 차단**이다. 그런데 화면 이동은 본질적으로 **의존성을 요구**한다.

```
FeatureReservation ──▶ FeaturePayment 화면으로 이동하고 싶다
       │
       └─ 그러려면 PaymentViewController 타입을 알아야 한다
          = import FeaturePayment
          = 모듈 의존성 발생

그런데 결제 완료 후 예약 화면으로 돌아가야 한다
       └─ import FeatureReservation
          = 🔴 순환 의존 → SPM 이 빌드를 거부한다
```

**핵심: 화면 이동은 양방향이지만 모듈 의존성은 단방향이어야 한다.** 이 모순이 A6의 전부다.

```
❌ 순환 (SPM 빌드 실패)
   FeatureReservation ⇄ FeaturePayment

✅ 해소 — 제3자가 양쪽을 안다
   FeatureReservation ──┐
                        ├──▶ (아무도 서로를 모른다)
   FeaturePayment ──────┘
            ▲
            │ 둘 다 아는 존재 = Coordinator (상위 레이어)
```

### Swift 구현 — 순환을 끊는 3가지 수단

```swift
// ① 프로토콜을 공용 모듈로 올린다 (가장 흔함)
// CoreNavigation 모듈 — Feature 들이 공통으로 의존
public protocol PaymentRoute {
    func makePaymentScreen(reservationId: String) -> UIViewController
}

// FeatureReservation 은 PaymentRoute 만 안다. FeaturePayment 를 모른다
final class ReservationViewModel {
    private let paymentRoute: PaymentRoute      // 구현체가 뭔지 모름
}
```

```swift
// ② 클로저 주입 — 가장 가벼움 (타입도 안 만든다)
final class ReservationViewModel {
    var onPaymentRequested: (String) -> Void = { _ in }
    //  ↑ 누가 처리하는지 모른다. 부르기만 한다
}
```

```swift
// ③ 라우트를 값으로 표현 — 딥링크와 통합될 때 강력 (L3 에서 확장)
public enum AppRoute {
    case payment(reservationId: String)
    case vehicleDetail(id: String)
}
// Feature 는 AppRoute 를 "발행"만 하고 해석은 상위가 한다
```

| 수단 | 비용 | 적합한 때 |
|---|---|---|
| 프로토콜 | 모듈 1개 추가 | 화면 생성 인자가 복잡할 때 |
| 클로저 | 거의 0 | 이동 경로가 1~2개일 때 ⭐ 기본값 |
| 라우트 enum | 해석기 필요 | **딥링크가 있을 때**(L3) |

> 💡 **면접 함정:** "무조건 Coordinator" 라고 답하면 과잉설계 의심을 받는다. **클로저 주입으로 충분한 경우가 실제로 많다.** 판단 기준을 말하는 게 시니어 신호다.

### iOS 함정

```
🔴 SPM 순환 의존은 에러 메시지가 불친절하다
   "cyclic dependency" 대신 이상한 심볼 에러로 나오는 경우가 있다
   ⇒ 모듈 추가 시 의존 방향을 그림으로 먼저 확정

🔴 공용 모듈(CoreNavigation)이 쓰레기통이 된다
   프로토콜 올릴 곳이 생기니 전부 올라간다 → 결국 God module
   ⇒ "두 개 이상의 Feature 가 필요로 하는 것만" 규칙

🔴 UIViewController 를 프로토콜 반환 타입에 쓰면 UIKit 의존이 전파된다
   ⇒ SwiftUI 전환 중이면 반환 타입을 추상화(some View / AnyView) 할지 결정 필요
```

---

## 🎤 즉시 인출 ①

```
Q. FeatureA 와 FeatureB 가 서로 화면 이동이 필요하다.
   순환 의존을 피하는 수단 3개? 그중 기본값으로 쓸 것?

Q. "무조건 Coordinator" 가 왜 감점인가?
```

<details><summary>답</summary>

프로토콜 공용모듈 / **클로저 주입(기본값)** / 라우트 enum.
Coordinator 무조건 = 과잉설계. 이동 경로 1~2개면 클로저가 맞다. **판단 기준을 말해야** 한다.
</details>

---

## L2 · Coordinator 가 정확히 해결하는 것

### 도메인 원리

Coordinator 는 "화면 전환 코드를 모아두는 곳"이 아니다. **화면이 자기 다음 화면을 모르게 만드는 장치**다.

```
❌ ViewController 가 다음 화면을 안다
   ReservationVC ──push──▶ PaymentVC
        │
        └─ 재사용 불가: "예약 후 결제" 흐름에만 쓸 수 있다
           A/B 테스트로 순서를 바꾸려면 VC 를 고쳐야 한다

✅ Coordinator 가 흐름을 소유한다
   ReservationVC ──"완료됐어요"──▶ Coordinator ──▶ 다음은 내가 정한다
        │
        └─ 재사용 가능: 같은 VC 를 다른 흐름에 넣을 수 있다
```

**한 줄:** Coordinator 는 **화면(what)과 흐름(when/where)을 분리**한다.

### Swift 구현

```swift
// 흐름을 소유하는 객체
final class ReservationFlowCoordinator {
    private let navigationController: UINavigationController
    private let paymentRoute: PaymentRoute      // L1 의 프로토콜

    func start() {
        let vm = ReservationViewModel()
        vm.onCompleted = { [weak self] reservationId in
            self?.showPayment(reservationId)     // ⭐ 다음 화면 결정은 여기
        }
        navigationController.setViewControllers([ReservationVC(vm: vm)], animated: false)
    }

    private func showPayment(_ id: String) {
        let vc = paymentRoute.makePaymentScreen(reservationId: id)
        navigationController.pushViewController(vc, animated: true)
    }
}
```

**RIBs 와의 대응** (우리 코드베이스 맥락):
```
Coordinator 패턴          RIBs
──────────────────────────────────────────────
Coordinator          ≒   Router      (화면 붙이기/떼기)
흐름 소유            ≒   Interactor  (비즈니스 결정)
child coordinator    ≒   child RIB attach
delegate/클로저 콜백  ≒   Listener 프로토콜
```

> 💡 **면접 답변:** *"RIBs 를 쓰면 Router 가 Coordinator 역할을 이미 합니다. Coordinator 를 따로 도입할 이유가 없고, 오히려 두 레이어가 겹칩니다. 제가 Coordinator 를 설명할 수 있는 건 같은 문제를 RIBs Router 로 풀어봤기 때문입니다."*
> → **패턴 이름을 아는 것보다 "우리는 어느 도구로 그 문제를 푸나"를 아는 게 강하다.**

**SwiftUI 에서는 다르다:**
```swift
// SwiftUI 는 네비게이션이 "상태"다 — Coordinator 가 push 를 부르지 않는다
@Observable
final class AppRouter {
    var path: [AppRoute] = []          // ⭐ 배열이 곧 네비게이션 스택

    func push(_ route: AppRoute) { path.append(route) }
    func popToRoot() { path.removeAll() }
}

// View
NavigationStack(path: $router.path) {
    ReservationView()
        .navigationDestination(for: AppRoute.self) { route in
            switch route {
            case .payment(let id): PaymentView(reservationId: id)
            case .vehicleDetail(let id): VehicleDetailView(id: id)
            }
        }
}
```

```
UIKit:   명령형 — coordinator.push(vc)        "가라"
SwiftUI: 선언형 — router.path.append(route)   "여기 있는 상태다"
                  ↑
         이 차이가 딥링크에서 결정적이다 (L3)
```

### iOS 함정

```
🔴 Coordinator 메모리 누수 — child coordinator 를 배열에 담고 안 지운다
   ⇒ 흐름 종료 시 childCoordinators.removeAll { $0 === finished }
     (RIBs 의 detachChild 를 안 부르는 것과 같은 버그)

🔴 UINavigationController delegate 를 Coordinator 가 가로채면
   시스템 back 제스처와 상태가 어긋난다
   ⇒ 뒤로가기를 유저가 했을 때도 Coordinator 가 알아야 한다
     (didShow 콜백에서 스택 동기화)

🔴 SwiftUI NavigationStack path 는 값 배열이라 Hashable 필요
   ⇒ AppRoute: Hashable. associated value 도 전부 Hashable
```

---

## 🎤 즉시 인출 ②

```
Q. Coordinator 가 해결하는 걸 한 줄로? (화면 전환 모아두기 ❌)
Q. RIBs 에서 Coordinator 역할을 하는 건?
Q. SwiftUI 네비게이션은 무엇으로 표현되나? (한 단어)
```

<details><summary>답</summary>

**화면(what)과 흐름(when/where)의 분리** — 화면이 자기 다음 화면을 모르게 한다.
RIBs → **Router**.
SwiftUI → **상태**(`path` 배열). 명령형 push 가 아니라 선언형.
</details>

---

## L3 · 딥링크 ⭐ — 여기가 네비게이션 설계를 결정한다

### 도메인 원리

딥링크는 "URL 로 화면 열기"가 아니다. **앱의 어느 상태로든 순간이동 요구**다.

```
greencar://reservation/123/payment

이 한 줄이 요구하는 것:
  ① 예약 화면을 만들고
  ② 예약 123 을 로드하고
  ③ 그 위에 결제 화면을 쌓고
  ④ 그런데 로그인이 안 되어 있으면 먼저 로그인
  ⑤ 그런데 앱이 이미 다른 화면에 있으면 그걸 정리하고
  ⑥ 그런데 앱이 완전히 죽어있었으면 초기화부터
```

**핵심: 딥링크는 "이동"이 아니라 "목표 상태 재구성"이다.**

```
❌ push 를 순서대로 부른다 (명령형)
   push(reservation) → push(payment)
        │
        └─ 실패 지점이 많다: 로그인 필요? 예약이 없는 예약번호? 이미 결제됨?
           중간에 하나 실패하면 어중간한 스택이 남는다

✅ 목표 상태를 선언하고 검증한다
   path = [.reservation(123), .payment(123)]
        │
        └─ 그런데 이 상태가 유효한가? 를 먼저 판정한다
```

### Swift 구현 — 3단계 파이프라인

```swift
// ① URL → 라우트 (파싱만. 판단 없음)
enum AppRoute: Hashable {
    case reservation(id: String)
    case payment(reservationId: String)
    case vehicleDetail(id: String)
}

struct DeepLinkParser {
    func parse(_ url: URL) -> [AppRoute]? {
        guard url.scheme == "greencar" else { return nil }
        switch url.pathComponents {
        case let c where c.count >= 3 && c[1] == "reservation":
            let id = c[2]
            if c.count >= 4 && c[3] == "payment" {
                return [.reservation(id: id), .payment(reservationId: id)]   // 스택 전체
            }
            return [.reservation(id: id)]
        default: return nil
        }
    }
}
```

```swift
// ② 라우트 → 게이트 검증 (여기가 실무의 90%)
enum RouteGate {
    case allowed
    case requiresLogin
    case requiresMembership
    case unavailable(reason: String)
}

protocol RouteGuard {
    func evaluate(_ routes: [AppRoute]) async -> RouteGate
}
```

```swift
// ③ 검증 통과 → 상태 반영
@Observable
final class AppRouter {
    var path: [AppRoute] = []
    private var pendingRoutes: [AppRoute]?          // ⭐ 로그인 후 이어가기용

    func handle(_ url: URL) async {
        guard let routes = parser.parse(url) else { return }

        switch await guard_.evaluate(routes) {
        case .allowed:
            path = routes                            // 선언적 대입 = 스택 전체 교체
        case .requiresLogin:
            pendingRoutes = routes                   // 보관
            path = [.login]
        case .requiresMembership:
            pendingRoutes = routes
            path = [.membershipSignup]
        case .unavailable(let reason):
            showToast(reason)                        // 이동 자체를 안 한다
        }
    }

    func didCompleteLogin() async {
        guard let pending = pendingRoutes else { return }
        pendingRoutes = nil
        await handle(routes: pending)                // ⭐ 재검증하고 이어간다
    }
}
```

**왜 `path = routes` (대입)이 `push` 보다 강한가:**
```
push 방식   현재 스택 위에 쌓는다 → 이전 화면이 뭐였는지에 결과가 의존한다
            앱이 이미 결제 화면이면 결제 위에 결제가 쌓인다

대입 방식   목표 상태를 그대로 만든다 → 이전 상태와 무관하게 결과가 같다
            = 멱등하다  ⭐

→ 오늘 배운 「명령은 상태를 지정한다」와 정확히 같은 원리다.
  push = delta / path 대입 = desired state
```

> 💡 **이게 A6 의 최대 소득이다.** 딥링크·차량제어·클러스터링이 전부 같은 원리로 수렴한다:
> **"변화(delta)를 지시하지 말고 목표 상태(desired state)를 선언하라."**

### iOS 함정

```
🔴 콜드 스타트 레이스 ⭐ 최다 버그
   앱이 죽어있을 때 딥링크로 열리면 URL 이 "초기화 완료 전에" 도착한다
   → 로그인 상태를 모르는 채로 게이트를 통과시키거나, 아예 무시된다
   ⇒ URL 을 큐에 담고 "부트 완료" 후 flush
     var queuedURL: URL?   →  didFinishBootstrap { flush() }

🔴 pendingRoutes 를 재검증 없이 그대로 쓰면 구멍
   로그인 후 pending 을 바로 path 에 넣으면
   "다른 계정으로 로그인" 했는데 남의 예약 화면이 열린다
   ⇒ 로그인 후 반드시 evaluate 다시 (위 코드의 handle 재호출)

🔴 push 알림 · 유니버설 링크 · 커스텀 스킴이 각각 다른 진입점
   AppDelegate/SceneDelegate 콜백이 3~4개로 갈린다
   ⇒ 전부 한 파서로 모은다. 진입점마다 로직 복사하면 반드시 어긋난다

🔴 SwiftUI path 대입 시 애니메이션이 부자연스럽다
   여러 화면을 한 번에 쌓으면 중간 화면이 스킵되어 보인다
   ⇒ 의도된 것이면 OK. 아니면 마지막 1개만 animated 로 분리
```

---

## 🎤 즉시 인출 ③ ⭐

```
Q. 딥링크는 "이동"이 아니라 무엇인가?
Q. path = routes (대입) 이 push 보다 강한 이유 한 단어?
Q. 딥링크 최다 버그 1개? 해법?
Q. 로그인 후 pendingRoutes 를 그대로 쓰면 안 되는 이유?
```

<details><summary>답</summary>

**목표 상태 재구성**.
대입은 **멱등**(이전 상태와 무관하게 결과가 같다) — 「명령은 상태를 지정」과 같은 원리.
**콜드 스타트 레이스** — URL 이 부트 완료 전에 도착 → 큐에 담고 부트 후 flush.
**다른 계정으로 로그인**했을 수 있다 → 반드시 재검증(evaluate).
</details>

---

## L4 · 네비 상태를 어디에 두나

### 도메인 원리

네비게이션 상태는 **두 곳에 동시에 존재**한다. 이게 어려움의 근원이다.

```
① 내가 만든 상태     router.path = [.reservation, .payment]
② 시스템이 가진 상태  UINavigationController.viewControllers
                     또는 SwiftUI 내부 스택
                            ↑
        유저가 back 제스처를 하면 ②만 바뀐다
        → ①과 ②가 어긋난다 (single source of truth 붕괴)
```

### Swift 구현

```swift
// UIKit — 시스템 변화를 내 상태에 되받는다
extension AppCoordinator: UINavigationControllerDelegate {
    func navigationController(_ nc: UINavigationController,
                              didShow vc: UIViewController, animated: Bool) {
        syncPath(with: nc.viewControllers)      // ⭐ 유저 back 을 반영
    }
}

// SwiftUI — path 가 양방향 바인딩이라 자동 (구조적 이점)
NavigationStack(path: $router.path) { ... }
//                    ↑ back 제스처 시 path 에서 자동 제거됨
```

**SwiftUI 가 구조적으로 유리한 지점이 여기다.** `path` 가 곧 SSOT 라서 어긋날 수 없다.

**상태 복원(state restoration):**
```swift
// path 가 Codable 이면 앱 종료 후 복원이 거의 공짜
enum AppRoute: Hashable, Codable { ... }

// 저장
UserDefaults.standard.set(try? JSONEncoder().encode(router.path), forKey: "navPath")

// 복원 — ⚠️ 그대로 쓰면 안 된다
if let data = ..., let saved = try? JSONDecoder().decode([AppRoute].self, from: data) {
    Task { await router.handle(routes: saved) }   // ⭐ 게이트 재검증 통과
}
```

> ⚠️ **복원도 딥링크와 같은 문제다.** 저장 시점에 유효했던 상태가 복원 시점에 유효하지 않을 수 있다(예약이 취소됨, 로그아웃됨). **복원 = 딥링크로 취급**하면 게이트 로직을 재사용할 수 있다.

### iOS 함정

```
🔴 UIKit 에서 내 상태와 시스템 상태를 둘 다 "쓰기" 하면 무한 루프
   didShow → syncPath → path 변경 감시 → push → didShow → ...
   ⇒ 한 방향만 쓰기. syncPath 는 "읽어서 맞추기"만

🔴 탭바 + 각 탭의 스택 = 스택이 N개
   딥링크가 어느 탭의 어느 스택으로 가야 하는지 애매해진다
   ⇒ AppRoute 에 탭 정보를 포함 (case payment(tab: .reservation, id:))

🔴 모달(sheet/fullScreenCover)은 path 에 안 들어간다
   presentation 은 별도 상태다 → 딥링크가 모달을 열어야 하면 별도 처리
   ⇒ enum Presentation { case none, payment(id:) } 를 path 와 나란히
```

---

## L5 · 네비게이션 테스트

### 도메인 원리

네비게이션 테스트가 어려운 이유: **UIKit/SwiftUI 에 붙어 있으면 테스트가 UI 테스트가 된다**(느리고 불안정).

```
✅ 해법: "무엇으로 갈지 결정하는 부분"을 UI 에서 떼어낸다

  파서       URL → [AppRoute]        순수 함수 = 단위 테스트 쉽다  ⭐
  게이트     [AppRoute] → RouteGate  의존성 주입 = 단위 테스트 쉽다 ⭐
  적용       path = routes           UI 붙어있음 = 여기만 UI 테스트
```

### Swift 구현

```swift
// ① 파서 — 가장 가치 높은 테스트 (버그가 여기서 제일 많다)
func test_deeplink_reservation_payment_buildsFullStack() {
    let routes = DeepLinkParser().parse(URL(string: "greencar://reservation/123/payment")!)
    XCTAssertEqual(routes, [.reservation(id: "123"), .payment(reservationId: "123")])
    //                      ↑ 스택 전체가 나오는지 = 목표 상태 재구성 검증
}

func test_deeplink_unknownScheme_returnsNil() {
    XCTAssertNil(DeepLinkParser().parse(URL(string: "http://evil.com/payment")!))
    //            ↑ 보안 테스트다. 스킴 검증 누락은 실제 취약점
}

// ② 게이트 — Protocol Witness 로 주입 (ios-testing 스킬 패턴)
func test_paymentRoute_whenLoggedOut_requiresLogin() async {
    let sut = RouteGuardImpl(session: .stub(isLoggedIn: false))
    let gate = await sut.evaluate([.payment(reservationId: "1")])
    XCTAssertEqual(gate, .requiresLogin)
}

// ③ 라우터 상태 전이 — UI 없이 검증 가능
func test_login_thenPendingRoute_isRevalidated() async {
    let guard_ = SpyRouteGuard(results: [.requiresLogin, .allowed])
    let sut = AppRouter(guard: guard_)

    await sut.handle(URL(string: "greencar://reservation/1/payment")!)
    XCTAssertEqual(sut.path, [.login])

    await sut.didCompleteLogin()
    XCTAssertEqual(guard_.evaluateCallCount, 2)     // ⭐ 재검증했는지
    XCTAssertEqual(sut.path, [.reservation(id: "1"), .payment(reservationId: "1")])
}
```

> 💡 **면접 답변:** *"네비게이션을 테스트하려면 결정 로직을 UI 에서 떼는 게 먼저입니다. URL 파서는 순수 함수라 단위 테스트가 쉽고, 실제 버그도 거기서 가장 많이 나옵니다. 게이트는 세션을 주입해서 로그인 분기를 검증합니다. path 대입만 UI 에 남기면 UI 테스트 표면이 최소화됩니다."*

### iOS 함정

```
🔴 AppRoute 에 Equatable 이 없으면 XCTAssertEqual 을 못 쓴다
   ⇒ Hashable 을 이미 요구하니 Equatable 은 공짜

🔴 스킴 검증 없는 파서 = 보안 구멍
   웹뷰가 임의 URL 로 openURL 을 호출할 수 있다
   ⇒ 스킴 + 호스트 화이트리스트. 유니버설 링크는 apple-app-site-association

🔴 딥링크 회귀는 수동 테스트로 안 잡힌다 (조합이 많다)
   ⇒ 파서 테이블 테스트(입력 URL 배열 → 기대 라우트) 로 한 번에 커버
```

---

## 🎤 즉시 인출 ④

```
Q. 네비게이션 테스트 3분할? 그중 가장 가치 높은 것?
Q. 상태 복원을 딥링크로 취급하는 이유?
Q. 파서 테스트인데 "보안 테스트" 인 케이스 1개?
```

<details><summary>답</summary>

**파서(순수함수, 최고가치) / 게이트(주입) / 적용(UI)**.
저장 시점에 유효했던 상태가 복원 시점엔 무효일 수 있다(예약 취소·로그아웃) → **게이트 재검증 필요 = 딥링크와 동일 문제**.
**알 수 없는 스킴/호스트를 nil 로 거절** — 웹뷰가 임의 URL 로 openURL 할 수 있어서.
</details>

---

## 🎯 면접 3층 답변 — "모듈 간 네비게이션 어떻게 하세요?"

> **① 도메인 위험 (10초)**
> *"모듈화의 목적은 의존성 차단인데 화면 이동은 양방향 의존을 요구합니다. 그대로 두면 SPM 순환 의존으로 빌드가 안 됩니다."*
>
> **② Swift 구현 (30초)** ⭐
> *"이동 경로가 1~2개면 클로저 주입으로 충분합니다. 경로가 많아지면 라우트를 `enum` 값으로 표현하고 Feature 는 발행만, 해석은 상위가 합니다. 저희는 RIBs 라서 Router 가 Coordinator 역할을 이미 하고 있어서 Coordinator 를 따로 두지 않습니다. SwiftUI 로 가면 네비게이션이 `path` 배열이라 상태가 되고, 딥링크는 `push` 를 순서대로 부르는 게 아니라 `path` 에 목표 스택을 대입합니다 — 그래야 이전 화면이 뭐였든 결과가 같아서 멱등합니다."*
>
> **③ iOS 함정 (20초)**
> *"가장 많이 겪는 건 콜드 스타트 레이스입니다. 앱이 죽어있을 때 딥링크가 오면 URL 이 초기화 완료 전에 도착해서 로그인 상태를 모르는 채 처리됩니다. URL 을 큐에 담고 부트 완료 후 flush 합니다. 그리고 로그인 게이트에 걸려서 보관한 라우트는 로그인 후 반드시 재검증합니다 — 다른 계정으로 로그인했을 수 있어서요."*

---

## 🔗 연결

| A6 개념 | 연결 |
|---|---|
| `path` 대입 = 멱등 | **`ios-06` ③ 「명령은 상태를 지정」** — 같은 원리 ⭐ |
| 게이트 재검증 | `ios-06` ⑥ 신뢰 경계 (복원 시점 재검증) |
| 콜드 스타트 큐잉 | `ios-06` ① 멱등키 "위험 구간 전에 기록" |
| Router ≒ Coordinator | `arch-a4-a8` 5축 번역표 (RIBs 를 다른 패턴 평면에) |
| 공용 모듈 God module | `arch-a3` DI · `arch-a2` 계층 격리 |
| Protocol Witness 테스트 | `ios-testing` 스킬 · `arch-a9`(예정) 테스트 전략 |

---

## 📌 압축 (CHEATSHEET 용)

```
A6 모듈 네비게이션
  문제      모듈 의존성은 단방향 / 화면 이동은 양방향 → 순환
  수단 3    클로저(기본값) · 프로토콜 공용모듈 · 라우트 enum(딥링크 있으면)
  ⛔        "무조건 Coordinator" = 과잉설계 감점
  Coordinator  화면(what)과 흐름(when/where) 분리. RIBs 는 Router 가 이미 함
  SwiftUI   네비게이션 = 상태(path 배열). 명령형 push 아님
  딥링크 ⭐  "이동"이 아니라 목표 상태 재구성. path 대입 = 멱등
            3단계: 파서(순수) → 게이트(로그인/자격) → 적용
  최다버그   콜드 스타트 레이스 → URL 큐잉 후 부트 완료 시 flush
            pendingRoutes 는 로그인 후 반드시 재검증(다른 계정 가능)
  테스트    파서(최고가치·보안포함) / 게이트(주입) / 적용(UI만)
  복원      딥링크로 취급 → 게이트 재사용
```
