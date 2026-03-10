FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /src
COPY pom.xml .
RUN mvn dependency:go-offline -B
COPY src/ src/
RUN mvn package -DskipTests -B

FROM eclipse-temurin:21-jre
COPY --from=build /src/target/*.jar /app/app.jar
COPY --from=build /src/src/main/resources/templates /app/templates
COPY --from=build /src/src/main/resources/static /app/static
WORKDIR /app
EXPOSE 80
ENTRYPOINT ["java", "-jar", "app.jar"]
