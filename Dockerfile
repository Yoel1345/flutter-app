FROM nginx:alpine

# Copy hasil build Flutter Web
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Copy file APK ke folder yang bisa didownload
COPY build/app/outputs/flutter-apk/app-release.apk /usr/share/nginx/html/app-release.apk

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]