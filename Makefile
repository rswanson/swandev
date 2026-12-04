.PHONY: lint eval e2e test

# The model that `make eval` and `make e2e` give to `claude -p`.
# Override it for one run: `make eval EVAL_MODEL=<model>`.
EVAL_MODEL ?= claude-haiku-4-5

lint:
	python3 scripts/lint.py

eval:
	python3 scripts/routing_eval.py --model $(EVAL_MODEL)

e2e:
	python3 scripts/e2e_eval.py --model $(EVAL_MODEL)

test: lint eval e2e
