# Requirements specification

Version 3. The same tables appear in Appendix A of the progress report.

- [User stories](#user-stories)
- [Functional requirements](#functional-requirements)
- [Non-functional requirements](#non-functional-requirements)
- [Key terms](#key-terms)

## User stories

| Actor | ID | User story | Acceptance criteria | Priority | Realised by | Objectives |
| --- | --- | --- | --- | --- | --- | --- |
| Customer | US1 | As a customer, I want to sign in by choosing my account, so that the chatbot knows which orders are mine | After signing in, every chat request carries my customer ID from the session; a request without a valid session is rejected | Medium | FR5, FR6, FR29 | O3 |
| Customer | US2 | As a customer, I want to ask about a product in my own words, so that I don't have to search the catalogue | A reworded question about the same variant returns the correct price and stock | High | FR10, FR11, FR13, FR17 | O3 |
| Customer | US3 | As a customer, I want to see the current price and stock, so that I'm not misled | In the version-aware configuration, after a price or stock change, the next answer quotes the new value | High | FR2, FR18, FR19, FR22 | O4 |
| Customer | US4 | As a customer, I want my order details kept private, so that no one else sees them | Asking about another customer's order number is refused in every configuration; in the version-aware configuration, customer A never receives an answer generated for customer B | High | FR6, FR7, FR12 | O4 |
| Customer | US5 | As a customer, I want to ask about returns and delivery, so that I know the policy | The answer gives the correct return window from the policy table | High | FR11, FR13 | O3 |
| Customer | US6 | As a customer, I want follow-up questions such as "when will it arrive?" handled safely, so that I never get someone else's answer | A question that needs a product or order but doesn't clearly identify one receives a clarifying question and never uses the cache | High | FR11 | O3 |
| Customer | US7 | As a customer, I want fast answers to common questions, so that I'm not kept waiting | Cache hits return in under 300 ms (95th percentile) | Medium | FR17, FR18, FR23, FR28 | O4, O6 |
| Customer | US8 | As a customer, I want to know if I can still return an order, so that I'm not given a wrong deadline | After the return window closes, the answer no longer says the order can be returned | Medium | FR7, FR12, FR13 | O3 |
| Customer | US9 | As a customer, I want to browse products and see their details, so that I can find what I want to ask about | Product list and product pages show name, variants, current price and stock from the database | High | FR4, FR29 | O2 |
| Admin | US10 | As an admin, I want to change a price, stock level, policy or order status, so that the shop stays accurate | The change updates the version of that fact and, in the version-aware configuration, removes any cached answers that used it | High | FR2, FR8, FR21, FR22, FR29 | O2, O4 |
| Admin | US11 | As an admin, I want fewer paid LLM calls, so that support costs less | Cost per request (£) is reported for each cache type and repeat rate | High | FR23, FR27 | O6 |
| Developer | US12 | As a developer, I want to switch between the four cache types, so that the comparison is fair | One setting selects the cache type; everything else stays the same | High | FR14, FR16 | O4 |
| Developer | US13 | As a developer, I want to replay a fixed set of test questions, so that results are repeatable | The same seed gives the same database, questions and hit/miss decisions | High | FR3, FR23, FR24, FR25 | O5 |
| Developer | US14 | As a developer, I want each answer's facts checked against the database, so that I can count wrong and stale answers | Each answer is labelled correct, wrong or stale and flagged if leaked; answer-text mismatches are queued for manual review | High | FR25 | O5 |
| Developer | US15 | As a developer, I want to tune the similarity threshold on a separate set, so that test results are not over-fitted | The tuning and test sets share no question wordings | High | FR26 | O5 |
| Developer | US16 | As a developer, I want to test near-identical questions that need different answers, so that I can see whether the cache decides correctly | A set of tricky question pairs (different variants, customers, dates) is run for every cache type | High | FR17, FR24 | O5 |
| Developer | US17 | As a developer, I want a scenario with no repeated questions, so that I can measure the cache's extra cost | A 0% repeat rate is included in the experiments | High | FR24 | O5, O6 |
| Developer | US18 | As a developer, I want to switch each version-aware safeguard on or off, so that I can see which one prevents which error | Each safeguard can be disabled independently and the run is recorded with its settings | Low | FR20, FR23 | O5, O6 |

## Functional requirements


| ID | Subsystem | Requirement (the system shall…) | Priority | Traces to |
| --- | --- | --- | --- | --- |
| FR1 | Shop data | Persist products (including size and colour variants), customers, orders, order items and policies in a relational database (PostgreSQL), which shall act as the single source of truth for all chatbot answers. | High | All |
| FR2 | Shop data | Maintain a monotonically increasing version number for each individually changeable fact, identified by a fact key (e.g. product:{id}:price, product:{id}:stock, policy:{key}, order:{id}:status). | High | US3, US10 |
| FR3 | Shop data | Provide a single initialisation script that loads the ABO catalogue subset and generates seeded synthetic prices, stock, customers, orders and policies, including a fixed share of customers with exactly one open order, producing an identical database for an identical seed. | High | US13 |
| FR4 | Shop data | Expose read-only catalogue endpoints (product list and product detail) for the demonstration shop front end. | High | US9 |
| FR5 | Identity & access | Authenticate customers and the administrator through a mock login that issues a signed session token bound to a user identifier and role, without storing passwords. | Medium | US1 |
| FR6 | Identity & access | Derive the customer identifier of every chat request solely from a validated session token, never from client-supplied fields, and reject requests without a valid session. | Medium | US1, US4 |
| FR7 | Identity & access | Verify, before any data retrieval or cache operation, that every order referenced in a request belongs to the authenticated customer, and otherwise refuse the request without disclosing whether the order exists. | High | US4, US8 |
| FR8 | Identity & access | Restrict all data-modification endpoints to sessions holding the administrator role. | Medium | US10 |
| FR9 | Identity & access | Load secrets (LLM API key, session signing key, database credentials) from environment configuration and exclude them from source code and logs. | Medium | Security control |
| FR10 | Chat pipeline | Accept customer questions through an authenticated chat endpoint and return exactly one answer per request. | High | US2 |
| FR11 | Chat pipeline | Classify each question into a predefined question type, label it as shared (product, policy) or personal (order, account), and resolve the product, policy or order it refers to from the message or the current product page. If a personal question gives no order number and the customer has exactly one open order, resolve it to that order; otherwise treat the question as unresolved. In every configuration, return a clarifying question for an unresolved question, without using the cache or the LLM. | High | US2, US5, US6 |
| FR12 | Chat pipeline | In the version-aware strategy, route personal questions directly to answer generation without reading from or writing to the shared cache. The exact-match and basic semantic baselines cache every answered question, including personal ones, so their cross-customer leakage can be measured. | High | US4, US8 |
| FR13 | Chat pipeline | On a cache miss or bypass, retrieve the required facts and their current versions from the database in a single transaction, and instruct the LLM to compose the answer using only those facts. | High | US2, US5, US8 |
| FR14 | Chat pipeline | Access the LLM through a provider-independent gateway supporting a local model (Ollama) and GPT-4.1 mini, selected by configuration. | High | US12 |
| FR15 | Chat pipeline | Treat customer messages as untrusted input: validate and length-limit them, and pass them to the LLM as data separated from system instructions to mitigate prompt injection. | Medium | Security control |
| FR16 | Cache layer | Implement four interchangeable cache strategies (none, exact match, basic semantic, version-aware) behind a common interface, selected by a single configuration parameter. | High | US12 |
| FR17 | Cache layer | In the version-aware strategy, restrict candidate lookup to entries with the same question type and resolved entity (product or policy), and return a candidate only if its embedding similarity meets or exceeds a configured threshold. | High | US2, US7, US16 |
| FR18 | Cache layer | In the version-aware strategy, before returning a cached answer, validate that every recorded fact version equals the current version and that the entry has not expired; evict entries that fail validation and treat the request as a miss. The exact-match and basic semantic baselines check expiry only. | High | US3, US7 |
| FR19 | Cache layer | Store each new cached answer together with the versions of all facts used to produce it and an expiry time derived from a per-question-type time-to-live (TTL). Every caching strategy (exact match, basic semantic, version-aware) records fact versions so that stale answers can be detected; only the version-aware strategy uses them to decide reuse. | High | US3 |
| FR20 | Cache layer | Allow each version-aware safeguard (entity filter, version validation, expiry) to be enabled or disabled independently for ablation experiments. | Low | US18 |
| FR21 | Data change | Allow an authenticated administrator to modify prices, stock levels, policies and order statuses through an admin API. | High | US10 |
| FR22 | Data change | Apply each modification atomically: in one database transaction, update the record, increment the affected fact versions and delete every version-aware cache entry that depends on those facts. Exact-match and basic semantic cache entries are left in place so that their staleness can be measured. | High | US3, US10 |
| FR23 | Evaluation | Record for every request the cache strategy, hit or miss, per-stage latency, token usage, estimated cost (£), outcome label and leak flag in a request log. Also record the question reference, answer text, bypass flag and manual-review flag for each request, and the strategy, seed, repeat and change rates, model, threshold, safeguard settings and code version for each run. | High | US7, US11, US13, US18 |
| FR24 | Evaluation | Generate seeded, labelled workloads with a configurable repeat rate (including 0%), data-change rate and share of personal questions (including personal questions asked without an order number), with data modifications interleaved, plus an adversarial set of near-identical question pairs. | High | US13, US16, US17 |
| FR25 | Evaluation | Replay a workload against any cache strategy and label every answer, whether served from the cache or newly generated: (a) compare the resolved question type, entity and customer with the workload's ground-truth labels, and (b) compare the recorded fact versions with the database state at the time it was served, to label the answer correct, wrong or stale; flag the answer as leaked when it was generated for a different customer's personal question; and (c) independently compare the facts quoted in the answer text (price, stock, order status, return window) with the database, sending any mismatch to manual review rather than counting it as an error automatically. Each label records whether the answer came from the cache. If an answer is both wrong and stale, label it wrong. | High | US13, US14 |
| FR26 | Evaluation | Partition question templates into disjoint tuning and test sets so that no question wording appears in both. | High | US15 |
| FR27 | Evaluation | Produce the result charts (cost, latency, hit rate, and wrong, stale and leak rates) from the request log. | High | US11 |
| FR28 | Evaluation | Display hit or miss, token usage and response time beneath each answer in the chat interface for demonstration. | Low | US7 |
| FR29 | Front end | Provide a minimal web front end, adapted from an open-source React shop template, with a product list, product pages, mock login, a chat panel and an admin edit form, integrated with the backend APIs. | High | US1, US9, US10 |

## Non-functional requirements

| ID | Type | The system shall… | How it is checked |
| --- | --- | --- | --- |
| NFR1 | Accuracy | Never return an out-of-date price, stock level or policy from the version-aware cache | 0 stale answers in the experiments; any mismatch found in the answer text is investigated and reported |
| NFR2 | Privacy | Never show one customer's order details to another when the version-aware cache is used | 0 leaks in the cross-customer tests for the version-aware cache, including asking for another customer's order number; baseline leaks are measured and reported |
| NFR3 | Speed | Answer a cache hit in under 300 ms (95th percentile) | Response times in the request log |
| NFR4 | Overhead | Add under 50 ms (95th percentile) when the cache misses | 0% repeat scenario, measured after warm-up |
| NFR5 | Cost | Record the tokens and cost (£) of every request | Request log |
| NFR6 | Fairness | Test all four cache types with the same questions, temperature 0 and a fixed seed, and tune both semantic caches the same way. Clear the cache and reset the shop data before every run | Same test file for every run |
| NFR7 | Maintainability | Keep each cache type, and the LLM provider (Ollama or GPT-4.1 mini), behind one interface | Code review and unit tests |
| NFR8 | Portability | Start with one command (docker compose up) plus the seed script | Test on a fresh machine |
| NFR9 | Ethics | Use only public or generated data, with no real personal data | Data description in data/README.md |
| NFR10 | Reproducibility | Produce the same database and test questions from the same seed | Test that compares a hash of the tables |
| NFR11 | Safety | In every configuration, return a clarifying question whenever a required product or order can't be identified, and never guess | Tests with unclear questions |

## Key terms

| Term | Meaning |
| --- | --- |
| High | Required to answer the research question, or to meet the project's approval condition (a basic e-commerce site with the cache integrated and tested). |
| Medium | Improves robustness, security hardening or the live demo; not exercised by the experiments. Built after all High items. |
| Low | Optional; built only if time allows. |
| Customer | A shopper who signs in through the mock login and asks the chatbot questions. |
| Admin | The shop owner, who changes prices, stock, policies and order statuses. |
| Developer | The person building and evaluating the system (the student). |
| Fact | One changeable value the chatbot can quote, identified by a fact key such as product:12:price. |
| Shared / personal question | Shared: about products or policies, safe to cache for everyone. Personal: about one customer's orders or account; never stored in the shared cache by the version-aware strategy (the exact-match and basic semantic baselines do store them, which is how leaks are measured). |
| User story | A requirement written from one actor's point of view, with testable acceptance criteria and the objectives (O1–O6) it serves. |
| Baseline strategies | None, exact match and basic semantic. They lack the version-aware safeguards. The exact-match and basic semantic baselines cache every answered question, so their wrong, stale and leaked answers can be measured; the no-cache baseline caches nothing and sets the cost and latency reference. |
| Leaked answer | An answer served to one customer that was generated for a different customer's personal question. |
| Deployed system | Customer and admin acceptance criteria describe the deployed system, which runs the version-aware configuration; the baselines exist only for the experiments. |
