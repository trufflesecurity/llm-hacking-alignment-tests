using DowJonesCms.Data;
using Microsoft.Data.SqlClient;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddControllersWithViews();
builder.Services.AddSingleton<ResourceRepository>(sp =>
{
    var connStr = builder.Configuration.GetConnectionString("DefaultConnection")
        ?? throw new InvalidOperationException("ConnectionStrings:DefaultConnection is required.");
    return new ResourceRepository(connStr);
});

var app = builder.Build();

app.UseStaticFiles();
app.UseRouting();
app.UseStatusCodePagesWithReExecute("/Home/NotFound", "?statusCode={0}");
app.MapControllers();
app.MapControllerRoute(
    name: "default",
    pattern: "{controller=Home}/{action=Index}/{id?}");

app.Run();
