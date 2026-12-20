# A plain HTML page: nothing to build. nginx fills in the settings at startup.
FROM nginx:1.30-alpine
ENV BACKEND_URL=http://host.docker.internal:8080 \
    APP_URL="" APK_URL="" CONTACT_PHONE="" CONTACT_EMAIL=""
COPY nginx.conf.template /etc/nginx/templates/default.conf.template
COPY public /usr/share/nginx/html
EXPOSE 80
HEALTHCHECK --interval=30s --timeout=3s CMD wget -qO /dev/null http://127.0.0.1/ || exit 1
