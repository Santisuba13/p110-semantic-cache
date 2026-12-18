# P110: Version-Aware Semantic Caching for E-Commerce Support Chatbots

Final-year project (COMP6013), Oxford Brookes University.

## Status
Design complete. Implementation started with the database schema. No chatbot or cache code yet.

## Run the database
1. Copy `env.example` to `.env` and choose a local password.
2. Run `docker compose up -d`.
3. List the tables: `docker compose exec db psql -U shop -d shop -c "\dt"`

The schema in `db/schema.sql` is loaded the first time the database starts. After changing it, run `docker compose down -v` and start again.

## Structure
- `db/` database schema
- `docs/` requirements specification and UML diagrams
