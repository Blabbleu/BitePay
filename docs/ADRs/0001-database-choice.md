# ADR 0001 – Database Choice

**Date:** 2025-10-12  
**Status:** Accepted  
**Supersedes:** None  
**Superseded by:** None

## Context
We need a database solution for the Tally webapp that supports multi-tenancy, transactions, and scalability.

## Decision
We will use **PostgreSQL** as our primary database engine.
- Supports JSONB and strong ACID guarantees.
- Compatible with both Spring Boot (JPA/Hibernate) and Prisma.
- Easily hosted on AWS RDS.

## Alternatives Considered
- MySQL: lacks native JSON indexing.
- MongoDB: weaker transactional guarantees.

## Consequences
- Schema migrations managed via Flyway.
- Need to ensure connection pooling (HikariCP) in Spring Boot.