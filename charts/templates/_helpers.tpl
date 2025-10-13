{{- define "template-helm.fullname" -}}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else if eq $name .Release.Name }}
{{- $name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" $name .Release.Name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}

{{- define "template-helm.labels" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/version: {{ .Chart.AppVersion }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
helm.sh/chart: {{ printf "%s-%s" .Chart.Name (.Chart.Version | replace "+" "_") }}
{{- end }}

{{- define "template-helm.selectorLabels" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{- define "template-helm.selectorApp" -}}
{{- if and .Values.services (hasKey .Values.services "service") -}}
  {{- $service := index .Values.services.service 0 | default dict -}}
  {{- if and $service (hasKey $service "selector") (hasKey $service.selector "app") -}}
{{ $service.selector.app | quote }}
  {{- else -}}
{{ .Chart.Name | quote }}
  {{- end -}}
{{- else -}}
{{ .Chart.Name | quote }}
{{- end -}}
{{- end }}

