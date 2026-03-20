# CI/CD에서 미리 빌드한 Next.js standalone 출력물을 복사 (output: 'standalone')
FROM node:22-alpine

WORKDIR /app

RUN addgroup -S appgroup && adduser -S appuser -G appgroup

# standalone에는 최소 node_modules가 포함되어 있음
COPY .next/standalone ./
COPY .next/static ./.next/static
COPY public ./public

USER appuser

EXPOSE 3000

ENV NODE_ENV=production
ENV PORT=3000
ENV HOSTNAME="0.0.0.0"
ENV NEXT_TELEMETRY_DISABLED=1

CMD ["node", "server.js"]
