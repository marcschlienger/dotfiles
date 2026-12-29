-- Rex reads only key bindings, actions, hosts and resume rules from this
-- file. Appearance and terminal behaviour are app settings; apply-settings.sh
-- sets them through the app's client actions.

-- Copy on selection puts the selection on the system clipboard, so the
-- selection-buffer paste becomes an ordinary paste.
rex.bind("cmd+shift+v", "pane.paste")
