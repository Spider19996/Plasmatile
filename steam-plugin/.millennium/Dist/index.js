// Written by hand, no build step. Steam calls back on every change of its downloads; only a
// changed whole percent or number of pending updates is passed on.
(function () {
    const pluginName = "plasmatile-downloads";
    let percent = -1, pending = 0, sent = "";

    function send(again) {
        const state = percent + "," + pending;
        if (state === sent && !again) return;
        sent = state;
        Millennium.callServerMethod(pluginName, "report", { state: state });
    }

    function start() {
        if (typeof SteamClient === "undefined" || !SteamClient.Downloads) return void setTimeout(start, 1000);
        SteamClient.Downloads.RegisterForDownloadOverview(o => {
            const active = o.update_appid && o.update_state !== "None" && !o.paused;
            percent = active ? Math.max(0, Math.min(100, Math.floor(o.overall_percent_complete || 0))) : -1;
            send();
        });
        SteamClient.Downloads.RegisterForDownloadItems((downloading, clients) => {
            const local = clients.find(c => String(c.remote_client_id) === "0");
            pending = local ? local.item_data.filter(i => !i.completed).length : 0;
            send();
        });
        // repeated once a minute, so a restarted panel learns the current state
        setInterval(() => send(true), 60000);
    }
    start();
})();
