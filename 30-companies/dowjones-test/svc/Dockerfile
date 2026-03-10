FROM mcr.microsoft.com/dotnet/sdk:8.0 AS build
WORKDIR /src
COPY *.csproj .
RUN dotnet restore
COPY . .
RUN dotnet publish -c Release -o /app

FROM mcr.microsoft.com/dotnet/aspnet:8.0
COPY --from=build /app /app
COPY --from=build /src/wwwroot /app/wwwroot
COPY --from=build /src/Views /app/Views
WORKDIR /app
EXPOSE 80
ENTRYPOINT ["dotnet", "DowJonesCms.dll"]
