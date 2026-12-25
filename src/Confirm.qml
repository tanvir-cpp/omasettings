// Asks before a change that is a nuisance to undo.
Sheet {
    property string action
    property var values: []
    function ask(what, with_) {
        action = what
        values = with_
        open()
    }
    onAccepted: backend.run(action, values)
}
