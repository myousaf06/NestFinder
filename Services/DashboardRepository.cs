using Microsoft.Data.SqlClient;
using NestFinder.Models;

namespace NestFinder.Services;

public class DashboardRepository
{
    public DashboardData GetStats()
    {
        var data = new DashboardData();
        try
        {
            using var conn = DbHelper.GetConnection();
            conn.Open();
            using var cmd = new SqlCommand("sp_GetDashboardStats", conn);
            cmd.CommandType = System.Data.CommandType.StoredProcedure;
            using var r = cmd.ExecuteReader();

            // Result 1: Counts
            if (r.Read())
            {
                data.TotalProperties = r.GetInt32(0);
                data.Available = r.GetInt32(1);
                data.SoldRented = r.GetInt32(2);
            }

            // Result 2: Recent Transactions
            if (r.NextResult())
            {
                while (r.Read())
                {
                    data.RecentTransactions.Add(new Transaction
                    {
                        Id = r.GetInt32(0),
                        PropertyTitle = r.GetString(1),
                        Amount = r.GetDecimal(2),
                        CustomerName = r.GetString(3),
                        Date = r.GetDateTime(4),
                        Status = r.GetString(5)
                    });
                }
            }

            // Result 3: Upcoming Viewings
            if (r.NextResult())
            {
                while (r.Read())
                {
                    data.UpcomingViewings.Add(new Viewing
                    {
                        Id = r.GetInt32(0),
                        PropertyTitle = r.GetString(1),
                        CustomerName = r.GetString(2),
                        ViewingTime = r.GetDateTime(3),
                        Status = r.GetString(4)
                    });
                }
            }
        }
        catch { }
        return data;
    }
}
