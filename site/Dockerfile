# Site estático do BritoBackup (página inicial, privacidade e termos), usado na tela de consentimento OAuth.
FROM nginxinc/nginx-unprivileged:alpine
LABEL org.opencontainers.image.source="https://github.com/ryver/BritoBackup" org.opencontainers.image.description="Site do BritoBackup (página inicial, privacidade, termos e retorno do login OAuth)"
COPY nginx.conf /etc/nginx/conf.d/default.conf
COPY index.html instalacao.html guia.html correcoes.html privacidade.html termos.html oauth-callback.html oauth-callback.js site.js britobackup-120.png britobackup-256.png card.png logo-120.png logo-512.png logo.svg /usr/share/nginx/html/
COPY telas/ /usr/share/nginx/html/telas/
COPY video/ /usr/share/nginx/html/video/
EXPOSE 8080
