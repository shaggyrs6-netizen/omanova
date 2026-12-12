import QtQml
import Quickshell
import Quickshell.Io
Process {
    id: speaker
    property string line: ""
    command: [Quickshell.env("OMANOVA_FIELD_RUNTIME")+"/.venv/bin/python","-B",
              Quickshell.env("OMANOVA_FIELD_RUNTIME")+"/observatory/my_night/speak.py"]
    signal unavailable()
    function readout(words) {
        if (running) return
        line=words+"\n"
        stdinEnabled=true
        running=true
    }
    onStarted: {write(line);stdinEnabled=false}
    onExited: code=>{if(code!==0) unavailable()}
}
