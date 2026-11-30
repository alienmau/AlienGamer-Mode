using System;
using System.IO;
using System.Management.Automation;
using System.Management.Automation.Runspaces;
using System.Threading;

internal static class RecoveryPickerHost
{
    [STAThread]
    private static int Main(string[] args)
    {
        if (args.Length != 1) return 2;
        string directory = Path.GetFullPath(args[0]);
        if (!File.Exists(Path.Combine(directory, "recovery-test.ini"))) return 3;
        try
        {
            // Match the installed test launcher; applies only to this process.
            Environment.SetEnvironmentVariable("PSExecutionPolicyPreference", "Bypass", EnvironmentVariableTarget.Process);
            using (Runspace runspace = RunspaceFactory.CreateRunspace())
            using (PowerShell instance = PowerShell.Create())
            {
                runspace.ApartmentState = ApartmentState.STA;
                runspace.ThreadOptions = PSThreadOptions.UseCurrentThread;
                runspace.Open();
                instance.Runspace = runspace;
                instance.AddCommand(Path.Combine(directory, "AlienGamerModeAgent.ps1"))
                    .AddParameter("IsolatedRecovery");
                instance.Invoke();
                if (!instance.HadErrors) return 0;
                File.WriteAllLines(Path.Combine(directory, "picker-host-errors.txt"),
                    System.Linq.Enumerable.Select(instance.Streams.Error, error => error.ToString()));
                return 1;
            }
        }
        catch (Exception error)
        {
            File.WriteAllText(Path.Combine(directory, "picker-host-errors.txt"), error.ToString());
            return 1;
        }
    }
}
