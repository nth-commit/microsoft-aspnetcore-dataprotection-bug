using Microsoft.AspNetCore.DataProtection;
using Microsoft.Extensions.DependencyInjection;

if (args.Length < 2)
{
    PrintUsage();
    return 1;
}

var command = args[0].ToLowerInvariant();
var value = args[1];
var keysPath = Path.GetFullPath(args.Length >= 3 ? args[2] : Path.Combine(AppContext.BaseDirectory, "..", "..", "..", "..", "shared-keys"));
const string applicationName = "DataProtectionVersionRepro";
const string purpose = "secret";

Directory.CreateDirectory(keysPath);

var services = new ServiceCollection();
services
    .AddDataProtection()
    .PersistKeysToFileSystem(new DirectoryInfo(keysPath))
    .SetApplicationName(applicationName);

using var serviceProvider = services.BuildServiceProvider();
var protector = serviceProvider
    .GetRequiredService<IDataProtectionProvider>()
    .CreateProtector(purpose);

switch (command)
{
    case "protect":
        Console.WriteLine(protector.Protect(value));
        return 0;

    case "unprotect":
        try
        {
            Console.WriteLine(protector.Unprotect(value));
            return 0;
        }
        catch (Exception ex)
        {
            Console.Error.WriteLine(ex);
            return 2;
        }

    default:
        PrintUsage();
        return 1;
}

static void PrintUsage()
{
    Console.Error.WriteLine("Usage:");
    Console.Error.WriteLine("  dotnet run --project src/DataProtection106 -- protect <secret> [keysPath]");
    Console.Error.WriteLine("  dotnet run --project src/DataProtection106 -- unprotect <payload> [keysPath]");
}
