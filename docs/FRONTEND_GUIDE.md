# Loagun Frontend 기술 문서

> 프론트엔드 수정 및 기능 추가 시 참고하는 내부 기술 문서

---

## 목차
1. [프로젝트 스펙](#1-프로젝트-스펙)
2. [디렉토리 구조](#2-디렉토리-구조)
3. [환경변수 설정](#3-환경변수-설정)
4. [CI/CD 파이프라인](#4-cicd-파이프라인)
5. [Docker 배포](#5-docker-배포)
6. [로컬 개발 환경](#6-로컬-개발-환경)
7. [백엔드 연동](#7-백엔드-연동)

---

## 1. 프로젝트 스펙

| 항목 | 버전 / 값 |
|------|----------|
| Node.js | 22 (LTS) |
| Next.js | ^16 (App Router) |
| React | ^19 |
| TypeScript | ^5 |
| Tailwind CSS | ^4 |
| Package Manager | pnpm |
| 컨테이너 | Docker + Docker Compose |
| CI/CD | GitHub Actions |

---

## 2. 디렉토리 구조

```
loagun_frontend/
│
├── .github/
│   └── workflows/
│       └── cicd.yml                # CI/CD 파이프라인
│
├── docs/
│   └── FRONTEND_GUIDE.md           # 이 문서
│
├── docker/
│   └── docker-compose.yml          # 운영 배포용
│
├── src/
│   └── app/                        # Next.js App Router
│       ├── layout.tsx              # 루트 레이아웃
│       ├── page.tsx                # 홈 페이지
│       └── globals.css             # 전역 스타일 (Tailwind)
│
├── public/                         # 정적 파일
├── .env.example                    # 환경변수 템플릿
├── .gitignore
├── Dockerfile                      # 운영 Docker 이미지
├── next.config.ts                  # Next.js 설정 (output: standalone)
├── tsconfig.json
├── postcss.config.mjs
├── eslint.config.mjs
└── package.json
```

---

## 3. 환경변수 설정

### 환경변수 목록

| 변수 | 설명 | 사용처 |
|------|------|--------|
| `API_BASE_URL` | 백엔드 API 서버 URL | 서버 컴포넌트 / Route Handler |

> **중요:** `NEXT_PUBLIC_` 접두사가 없는 변수는 서버 사이드에서만 접근 가능합니다.
> 클라이언트 컴포넌트에서 백엔드를 호출해야 할 경우 Next.js Route Handler를 BFF로 사용하세요.

### 로컬 개발 환경변수 (.env.local, gitignore됨)
```
API_BASE_URL=http://localhost:8080
```

### 운영 환경변수 (docker-compose.yml 또는 서버에 직접 주입)
```
API_BASE_URL=https://api.loagun.com
```

---

## 4. CI/CD 파이프라인

### 워크플로우 파일
`.github/workflows/cicd.yml`

### 실행 조건 및 Job 흐름

```
push / PR
    │
    ▼
[build]  pnpm install + pnpm build → .next/standalone artifact 업로드
    │
    ▼
[lint]   pnpm lint → 실패 시 파이프라인 중단
    │
    ▼ (main/develop push 시에만)
[docker] artifact 다운로드 → docker build → Docker Hub push
```

| 브랜치 | build | lint | docker push |
|--------|-------|------|-------------|
| `feature/**`, `fix/**` | ✅ | ✅ | ❌ |
| `develop` | ✅ | ✅ | ✅ `:develop` 태그 |
| `main` | ✅ | ✅ | ✅ `:latest` + `:<sha>` 태그 |

### 필요한 GitHub Secrets

| Secret | 설명 |
|--------|------|
| `DOCKER_USERNAME` | Docker Hub 계정명 |
| `DOCKER_TOKEN` | Docker Hub Access Token |

### 빌드 아티팩트 구조

CI에서 빌드 후 다음 경로를 아티팩트로 업로드:
- `.next/standalone/` — 서버 실행 파일 + 최소 node_modules
- `.next/static/` — 클라이언트 번들 (CSS, JS)
- `public/` — 정적 파일

Docker job에서 이 아티팩트를 다운로드하여 이미지 빌드에 사용.

---

## 5. Docker 배포

### Dockerfile 설계 원칙
- **사전 빌드 방식**: CI에서 `pnpm build`로 빌드 후 결과물만 이미지에 복사
  - 이미지 크기 최소화 (node_modules 전체 불필요)
  - Docker 빌드 시간 단축
- **standalone 출력**: `next.config.ts`의 `output: "standalone"` 설정으로 자체 실행 가능한 서버 생성
- **비루트 사용자**: `appuser`로 실행 (보안)

### 운영 배포

```bash
# .env 파일 준비 (.env.example 참고)
cp .env.example .env
vi .env

# 컨테이너 실행
docker compose -f docker/docker-compose.yml up -d

# 로그 확인
docker logs loagun-frontend
```

### Docker 이미지 직접 실행

```bash
docker run -d \
  -p 3000:3000 \
  -e API_BASE_URL=http://your-backend:8080 \
  loagun-frontend:latest
```

---

## 6. 로컬 개발 환경

### 사전 요구사항
- Node.js 22+
- pnpm (`npm install -g pnpm` 또는 https://pnpm.io/installation)
- 백엔드 서버 실행 중 (또는 `docker compose -f ../loagun_backend/docker/docker-compose.dev.yml up -d`)

### 개발 서버 실행

```bash
# 의존성 설치
pnpm install

# .env.local 생성 (gitignore됨)
echo "API_BASE_URL=http://localhost:8080" > .env.local

# 개발 서버 시작 (Turbopack)
pnpm dev
```

브라우저에서 http://localhost:3000 접속

### 주요 명령어

```bash
pnpm dev      # 개발 서버 (Turbopack, 포트 3000)
pnpm build    # 프로덕션 빌드 (standalone 출력)
pnpm start    # 프로덕션 서버 실행
pnpm lint     # ESLint 검사
```

---

## 7. 백엔드 연동

백엔드 API 서버: `loagun_backend` (포트 8080)

### 서버 컴포넌트에서 API 호출 (권장)

```typescript
// src/lib/api.ts
const API_BASE_URL = process.env.API_BASE_URL ?? "http://localhost:8080";

export async function fetchCharacter(name: string) {
  const res = await fetch(`${API_BASE_URL}/api/v1/characters/${encodeURIComponent(name)}/armory`, {
    next: { revalidate: 300 }, // 5분 캐시 (백엔드 캐시 TTL과 동일)
  });

  if (!res.ok) throw new Error("캐릭터 조회 실패");
  return res.json();
}
```

### 클라이언트 컴포넌트에서 API 호출 (Route Handler BFF 경유)

```typescript
// src/app/api/characters/[name]/route.ts
export async function GET(
  request: Request,
  { params }: { params: { name: string } }
) {
  const res = await fetch(
    `${process.env.API_BASE_URL}/api/v1/characters/${params.name}/armory`
  );
  const data = await res.json();
  return Response.json(data);
}
```

### 백엔드 API 응답 형식

```typescript
// 모든 백엔드 응답 공통 포맷
interface ApiResponse<T> {
  success: boolean;
  message: string;
  data: T;
}
```

### 주요 API 엔드포인트

| 엔드포인트 | 설명 |
|-----------|------|
| `GET /api/v1/characters/{name}/armory` | 캐릭터 전체 정보 |
| `GET /api/v1/characters/{name}/profile` | 캐릭터 프로필 |
| `GET /api/v1/characters/{name}/siblings` | 원정대 목록 |
| `GET /api/v1/news/notices` | 공지사항 |
| `GET /api/v1/news/events` | 이벤트 목록 |
| `GET /api/v1/contents/calendar` | 컨텐츠 캘린더 |
| `GET /api/v1/auctions/options` | 경매장 검색 옵션 |
| `POST /api/v1/auctions/items` | 경매장 아이템 검색 |
