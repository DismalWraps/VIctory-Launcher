// VIctory-Launcher.exe: runs launcher.ps1 in itself (Windows PowerShell's engine, which every
// Windows has), so that the launcher is a program of its own: one process, its own symbol, no
// console window. Built by build.ps1 (scripts\build-launcher.ps1 in a fork) with the compiler
// Windows brings.
//
// It looks for the script beside itself (scripts\launcher.ps1, as in a fork's folder, then
// launcher.ps1) and passes its own arguments on (-Prepare, -Verify, -Install <project>, ...).
// What the script says of an error it could not go on from is shown in a box.
using System;
using System.IO;
using System.Management.Automation;
using System.Management.Automation.Runspaces;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading;

static class Program
{
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    static extern int MessageBoxW(IntPtr owner, string text, string caption, uint type);

    [STAThread]
    static int Main(string[] args)
    {
        string here = Path.GetDirectoryName(Assembly.GetExecutingAssembly().Location);
        string script = Path.Combine(here, "scripts", "launcher.ps1");
        if (!File.Exists(script)) script = Path.Combine(here, "launcher.ps1");
        if (!File.Exists(script))
        {
            MessageBoxW(IntPtr.Zero, "scripts\\launcher.ps1 was not found beside this program:\n" + here, "VIctory", 0x10);
            return 2;
        }
        try
        {
            // The window is the script's (WPF): on this thread, which is a single-threaded apartment.
            InitialSessionState state = InitialSessionState.CreateDefault();
            state.ExecutionPolicy = Microsoft.PowerShell.ExecutionPolicy.Bypass;
            state.ApartmentState = ApartmentState.STA;
            state.ThreadOptions = PSThreadOptions.UseCurrentThread;
            using (Runspace space = RunspaceFactory.CreateRunspace(state))
            {
                space.Open();
                using (PowerShell shell = PowerShell.Create())
                {
                    shell.Runspace = space;
                    shell.AddCommand(script);
                    for (int i = 0; i < args.Length; i++)
                    {
                        if (!args[i].StartsWith("-")) { shell.AddArgument(args[i]); continue; }
                        string name = args[i].Substring(1);
                        if (i + 1 < args.Length && !args[i + 1].StartsWith("-")) shell.AddParameter(name, args[++i]);
                        else shell.AddParameter(name);
                    }
                    shell.Invoke();
                    if (shell.Streams.Error.Count > 0 && Array.IndexOf(args, "-Shot") < 0 && Array.IndexOf(args, "-PrintStart") < 0)
                    {
                        StringBuilder said = new StringBuilder();
                        foreach (ErrorRecord error in shell.Streams.Error)
                        {
                            if (said.Length > 1500) break;
                            said.AppendLine(error.ToString());
                            if (error.InvocationInfo != null) said.AppendLine(error.InvocationInfo.PositionMessage);
                        }
                        MessageBoxW(IntPtr.Zero, said.ToString(), "VIctory", 0x30);
                    }
                }
            }
            return 0;
        }
        catch (Exception e)
        {
            MessageBoxW(IntPtr.Zero, e.Message, "VIctory", 0x10);
            return 1;
        }
    }
}
