FROM ghcr.io/gitleaks/gitleaks:v8.30.1@sha256:c00b6bd0aeb3071cbcb79009cb16a60dd9e0a7c60e2be9ab65d25e6bc8abbb7f

LABEL "com.github.actions.name"="Gitleaks Scanner"
LABEL "com.github.actions.description"="Retired January 1, 2027. Runs Gitleaks v8.30.1 without further updates."
LABEL "com.github.actions.icon"="shield"
LABEL "com.github.actions.color"="purple"
LABEL "repository"="https://github.com/DariuszPorowski/github-action-gitleaks"

COPY .gitleaks/* /.gitleaks/
COPY entrypoint.sh /entrypoint.sh
USER root
ENTRYPOINT ["/entrypoint.sh"]
