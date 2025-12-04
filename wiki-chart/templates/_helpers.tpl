{{/*
Common template helpers
*/}}
{{- define "wiki.fullname" -}}
{{ include "wiki-chart.name" . }}-{{ .Release.Name }}
{{- end -}}

{{- define "wiki-chart.name" -}}
{{ .Chart.Name }}
{{- end -}}