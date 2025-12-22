{{- define "template-helm.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else if .Values.global.projeto }}
{{- .Values.global.projeto | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}

{{- define "template-helm.commonLabels" -}}
app.kubernetes.io/name: {{ .Values.global.projeto | default .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Chart.AppVersion | default "latest" }}
app.kubernetes.io/managed-by: {{ .Release.Service | default "Helm" }}
app.kubernetes.io/namespace: {{ .Values.global.namespace | default .Release.Namespace }}
app.kubernetes.io/ambiente: {{ .Values.global.ambiente | default "desconhecido" }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name (.Chart.Version | replace "+" "_") }}
{{- end }}

{{- define "template-helm.optionalAppLabel" -}}
{{- if .Values.global.projeto }}
app: {{ .Values.global.projeto }}
{{- end }}
{{- end }}

{{- define "template-helm.selectorApp" -}}
{{- $defaultApp := (.Values.global.projeto | default (.Values.fullnameOverride | default .Chart.Name)) -}}

{{- if and .Values.services (hasKey .Values.services "service") -}}
  {{- $service := index .Values.services.service 0 | default dict -}}
  {{- if and $service (hasKey $service "selector") (hasKey $service.selector "app") -}}
{{- $service.selector.app | default $defaultApp | quote -}}
  {{- else -}}
{{- $defaultApp | quote -}}
  {{- end -}}
{{- else -}}
{{- $defaultApp | quote -}}
{{- end -}}
{{- end }}

{{- define "template-helm.selectorLabels" -}}
app: {{ include "template-helm.selectorApp" . }}
app.kubernetes.io/name: {{ .Values.global.projeto | default .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}
