# CareerSprint AI

A feedback loop for students after job rejections. Log a rejection, get an
AI-generated analysis (skill gaps + action plan), and track patterns over time.

**Status: in development.**

## Stack
Spring Boot 3 (Java 21) · PostgreSQL 16 · Redis 7 · React (Vite + TypeScript)

## Run locally
```bash
docker compose up -d            # Postgres + Redis
cd backend
mvn spring-boot:run             # API on http://localhost:8080
```
- Health check: http://localhost:8080/actuator/health
- API docs (once controllers exist): http://localhost:8080/swagger-ui.html

## Planned architecture
- Idempotent `POST /api/rejections` (Idempotency-Key header)
- Transactional outbox (`analysis_jobs`) -> Redis Streams -> worker with retry/backoff + dead-letter
- Redis token-bucket rate limiting on the AI endpoint
- Redis-cached dashboard aggregates
