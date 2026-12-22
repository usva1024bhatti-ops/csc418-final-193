FROM amazoncorretto:17

WORKDIR /app

COPY target/shopcalc-1.0.jar app.jar

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "app.jar"]
