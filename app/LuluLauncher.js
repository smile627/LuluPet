var fso = new ActiveXObject("Scripting.FileSystemObject");
var shell = new ActiveXObject("WScript.Shell");

var appDir = fso.GetParentFolderName(WScript.ScriptFullName);
var logDir = fso.BuildPath(appDir, "logs");
if (!fso.FolderExists(logDir)) {
    fso.CreateFolder(logDir);
}

var logPath = fso.BuildPath(logDir, "launcher_trace.txt");
var log = fso.OpenTextFile(logPath, 2, true);
log.WriteLine("launcher_started");
log.WriteLine("script=" + WScript.ScriptFullName);

var ps = shell.ExpandEnvironmentStrings("%SystemRoot%\\System32\\WindowsPowerShell\\v1.0\\powershell.exe");
var host = fso.BuildPath(appDir, "LuluHost.ps1");
var command = "\"" + ps + "\" -NoLogo -NoProfile -ExecutionPolicy Bypass -STA -WindowStyle Hidden -File \"" + host + "\"";

log.WriteLine("powershell=" + ps);
log.WriteLine("host=" + host);
log.WriteLine("before_shell_run");

try {
    var rc = shell.Run(command, 0, false);
    log.WriteLine("shell_run_return=" + rc);
} catch (e) {
    log.WriteLine("launcher_error_number=" + e.number);
    log.WriteLine("launcher_error_description=" + e.description);
    log.Close();
    shell.Popup("Lulu launcher failed. Please send app\\logs\\launcher_trace.txt.", 0, "Lulu", 16);
    WScript.Quit(1);
}

log.WriteLine("launcher_finished");
log.Close();
