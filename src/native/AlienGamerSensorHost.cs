using System;
using System.Diagnostics;
using System.IO;
using System.ComponentModel;
using System.Runtime.InteropServices;
using System.Security.Principal;
using System.Threading;

// GUI subsystem: no console, terminal tab, or resident PowerShell.
internal static class AlienGamerSensorHost
{
    [DllImport("kernel32.dll", SetLastError=true)]
    private static extern bool GetExitCodeProcess(IntPtr process, out uint exitCode);
    [DllImport("kernel32.dll", SetLastError=true)]
    private static extern bool TerminateProcess(IntPtr process, uint exitCode);
    [DllImport("kernel32.dll", SetLastError=true)]
    private static extern uint WaitForSingleObject(IntPtr handle, uint milliseconds);
    private static readonly string DataRoot = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "AlienGamerMode");
    private static void Log(string message)
    {
        File.AppendAllText(Path.Combine(DataRoot, "hwinfo-task.log"), DateTime.Now.ToString("o") + " NativeHost: " + message + Environment.NewLine);
    }

    internal static bool StopOwnedSensor(Process sensor, uint timeout)
    {
        // Process.Start owns this handle. Never reopen the child by PID.
        IntPtr handle = sensor.Handle;
        if (WaitForSingleObject(handle, 0) == 0) return false;
        try { sensor.CloseMainWindow(); }
        catch (InvalidOperationException) { if (WaitForSingleObject(handle, 0) == 0) return false; throw; }
        uint wait = WaitForSingleObject(handle, timeout);
        if (wait == 0) return false;
        if (wait != 258) throw new Win32Exception(Marshal.GetLastWin32Error());
        // Sensors-only HWiNFO often hides to the tray on WM_CLOSE. The owned
        // child must exit before the scheduled host can finish and be restarted.
        if (!TerminateProcess(handle, 0) && WaitForSingleObject(handle, 0) != 0)
            throw new Win32Exception(Marshal.GetLastWin32Error());
        if (WaitForSingleObject(handle, 2000) != 0) throw new TimeoutException("HWiNFO did not exit after termination.");
        return true;
    }
    [STAThread]
    private static int Main()
    {
        Directory.CreateDirectory(DataRoot);
        using (var mutex = new Mutex(false, "Local\\AlienGamerMode.SensorHost"))
        {
            bool acquired = false;
            try
            {
                try { acquired = mutex.WaitOne(0); } catch (AbandonedMutexException) { acquired = true; }
                if (!acquired) return 0;
                bool elevated = new WindowsPrincipal(WindowsIdentity.GetCurrent()).IsInRole(WindowsBuiltInRole.Administrator);
                Log("Inicio; Elevado=" + elevated);
                if (!elevated) throw new InvalidOperationException("La tarea de sensores debe ejecutarse con privilegios elevados.");
                string executable = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), "HWiNFO64", "HWiNFO64.exe");
                if (!File.Exists(executable)) throw new FileNotFoundException("No se encontro HWiNFO64.", executable);
                // Do not take ownership of sensors launched outside this host.
                Process[] existing = Process.GetProcessesByName("HWiNFO64");
                foreach (Process process in existing) process.Dispose();
                if (existing.Length != 0) { Log("HWiNFO ya estaba activo; no se toma propiedad."); return 0; }
                string stopSignal = Path.Combine(DataRoot, "stop-hwinfo.signal");
                Log("Signal=" + stopSignal);
                DateTime launchStarted = DateTime.UtcNow;
                using (Process sensor = Process.Start(new ProcessStartInfo(executable) {
                    // HWiNFO requests elevation even when launched by the elevated task.
                    // ShellExecute handles that request and returns the new process handle.
                    UseShellExecute = true, WorkingDirectory = Path.GetDirectoryName(executable), WindowStyle = ProcessWindowStyle.Minimized
                }))
                {
                    if (sensor == null) throw new InvalidOperationException("HWiNFO no devolvio un proceso.");
                    if (sensor.HasExited || sensor.StartTime.ToUniversalTime() < launchStarted ||
                        !String.Equals(sensor.MainModule.FileName, executable, StringComparison.OrdinalIgnoreCase))
                        throw new InvalidOperationException("No se pudo comprobar la propiedad del proceso HWiNFO iniciado.");
                    Log("HWiNFO iniciado; PID=" + sensor.Id);
                    Log("Vigilando cierre.");
                    // Poll the kernel directly; no STA message-pumping waits on a GUI process.
                    IntPtr handle = sensor.Handle;
                    for (;;)
                    {
                        uint wait = WaitForSingleObject(handle, 150);
                        if (wait == 0) break;
                        if (wait != 258) throw new Win32Exception(Marshal.GetLastWin32Error());
                        if (File.Exists(stopSignal))
                        {
                            Log("Solicitud de cierre recibida.");
                            bool forced = StopOwnedSensor(sensor, 2500);
                            Log(forced ? "El hijo propio no cerro a tiempo; se uso terminacion forzada." : "Cierre cooperativo confirmado.");
                            File.Delete(stopSignal);
                            break;
                        }
                    }
                    uint exitCode;
                    if (!GetExitCodeProcess(handle, out exitCode)) throw new Win32Exception(Marshal.GetLastWin32Error());
                    Log("HWiNFO termino; Codigo=" + exitCode);
                    return 0;
                }
            }
            catch (Exception error) { Log("ERROR: " + error); return 1; }
            finally { if (acquired) mutex.ReleaseMutex(); }
        }
    }
}
