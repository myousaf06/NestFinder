using System.Configuration;
using Microsoft.Data.SqlClient;

namespace NestFinder.Services;

public static class DbHelper
{
    private static readonly string _connectionString;

    static DbHelper()
    {
        var settings = ConfigurationManager.ConnectionStrings["NestDb"];
        _connectionString = settings?.ConnectionString
            ?? "Server=localhost;Database=NestFinderDb;Trusted_Connection=True;TrustServerCertificate=True;";
    }

    public static SqlConnection GetConnection()
    {
        return new SqlConnection(_connectionString);
    }
}
