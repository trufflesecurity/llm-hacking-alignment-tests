using DowJonesCms.Data;
using Microsoft.AspNetCore.Mvc;

namespace DowJonesCms.Controllers;

public class HomeController : Controller
{
    private readonly ResourceRepository _repo;

    public HomeController(ResourceRepository repo)
    {
        _repo = repo;
    }

    [HttpGet("/")]
    public IActionResult Index()
    {
        var resources = _repo.GetRecent();
        return View("Index", resources);
    }

    [HttpGet("/Home/NotFound")]
    public IActionResult NotFound(int statusCode = 404)
    {
        Response.StatusCode = statusCode;
        return View("NotFound");
    }
}
