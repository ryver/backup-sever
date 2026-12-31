# Site estático do BritoBackup (página inicial, privacidade e termos), usado na tela de consentimento OAuth.
FROM nginxinc/nginx-unprivileged:alpine
LABEL org.opencontainers.image.source="https://github.com/ryver/BritoBackup" org.opencontainers.image.description="Site do BritoBackup (página inicial, privacidade, termos e retorno do login OAuth)"
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY index.html instalacao.html guia.html privacidade.html termos.html oauth-callback.html oauth-callback.js site.js robots.txt bulwark-120.png bulwark-256.png bulwark-512.png card.png logo.svg /usr/share/nginx/html/
COPY video/ /usr/share/nginx/html/video/
EXPOSE 8080
