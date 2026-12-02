#!/usr/bin/env bash

set -e

readonly NAMESPACE="${1}"
readonly RELEASE_NAME="${2}"
readonly STATUS_TYPE="${3:-Ready}"
readonly LIMIT="${5:-180}"

KEYCLOAK_RESOURCE="${4:-keycloak}"
[[ "${STATUS_TYPE}" == "Done" ]] && KEYCLOAK_RESOURCE="keycloakrealmimport"
readonly KEYCLOAK_RESOURCE

# for keycloak cluster
readonly GO_TEMPLATE='
  {{- range .items }}
    {{- $gen := .metadata.generation }}{{- $ok := false }}
    {{- with .status }}{{- range .conditions }}
      {{- if and (eq .type "'"${STATUS_TYPE}"'") (eq .status "True") (or (not .observedGeneration) (eq .observedGeneration $gen)) }}{{- $ok = true }}{{- end }}
    {{- end }}{{- end }}
    {{- if not $ok }}0{{- end }}
  {{- end -}}
'

function cmd() {
  kubectl --namespace "${NAMESPACE}" get "${KEYCLOAK_RESOURCE}" --selector "app.kubernetes.io/instance=${RELEASE_NAME}" "${@}"
}

COUNT=1
while true; do
  STATUS="$(cmd --output "go-template=${GO_TEMPLATE}")"
  if [[ "${STATUS}" != "" && "${COUNT}" -le "${LIMIT}" ]]; then
    sleep 1
    (( ++COUNT ))
  elif [[ "${COUNT}" -gt "${LIMIT}" ]]; then
    >&2 echo "$(basename "${0}"): Wait timeout exceeded."
    exit 1
  else
    echo
    cmd
    break
  fi
done
