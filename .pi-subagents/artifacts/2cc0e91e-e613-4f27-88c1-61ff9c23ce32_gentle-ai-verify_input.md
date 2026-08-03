# Task for gentle-ai-verify

Run final repository validation for the current accounting correction. Do not edit files or mutate development finance data.

You are authorized to run exactly these commands:
1. `git diff --check`
2. `DB_HOST=127.0.0.1 DB_PORT=5433 POSTGRES_USER=sure_user POSTGRES_PASSWORD=sure_password POSTGRES_DB=sure_test bin/rails test`

Report exact outcomes, run/assertion/failure counts, and whether failures are caused by the current transfer/net-worth changes or appear unrelated/pre-existing. Do not run any other command. Skill resolution: none.