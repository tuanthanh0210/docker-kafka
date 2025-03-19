multisig:
	curl -X POST http://localhost:8083/connectors -H "Content-Type: application/json" -d @rimosafe-multisig-connector.json | jq .

flip-vault-dev:
	curl -X POST http://localhost:8083/connectors -H "Content-Type: application/json" -d @flip-vault-dev.json | jq .

offset:
	curl -X GET http://localhost:8083/connectors/rimosafe-multisig-connector/status | jq '.tasks[0]'