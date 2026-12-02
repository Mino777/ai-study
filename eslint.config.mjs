import { defineConfig, globalIgnores } from "eslint/config";
import nextVitals from "eslint-config-next/core-web-vitals";
import nextTs from "eslint-config-next/typescript";

const eslintConfig = defineConfig([
  ...nextVitals,
  ...nextTs,
  {
    // 2026-12-02: SSG 페이지는 서버 HTML 과 첫 렌더를 맞추려고 마운트 후 effect 에서
    // localStorage·DOM 값을 읽어 상태를 채운다(하이드레이션 안전 패턴). React Compiler 규칙이
    // 이를 error 로 잡지만 useSyncExternalStore 전환은 화면별 검증이 필요해 warn 으로 둔다.
    // 새 코드에선 가능하면 lazy init / 이벤트 핸들러에서 상태를 바꿀 것.
    rules: { "react-hooks/set-state-in-effect": "warn" },
  },
  // Override default ignores of eslint-config-next.
  globalIgnores([
    // Default ignores of eslint-config-next:
    ".next/**",
    "out/**",
    "build/**",
    "next-env.d.ts",
  ]),
]);

export default eslintConfig;
