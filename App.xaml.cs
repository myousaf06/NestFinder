using System.Windows;

namespace NestFinder
{
    public partial class App : Application
    {
        protected override void OnStartup(StartupEventArgs e)
        {
            base.OnStartup(e);
            NestFinder.Helpers.ThemeHelper.Initialize();
        }
    }
}
