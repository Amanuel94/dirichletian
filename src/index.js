import './main.css';
import { Elm } from './Main.elm';

async function startElm() {
    const flags = await fetch("data.json")
        .then(res => res.json())
        .catch(e => {
            console.error(e);
            return null;
        });

    var app = Elm.Main.init({
        node: document.getElementById('root'),
        flags: flags
    });

    // app.ports.requestResource.subscribe(async function(path) {
    //     console.log(path)
    //     const res = await fetch(path)
    //         .then(res => res.text())
    //         .catch(e => {
    //             console.error(e);
    //             return null;
    //         });

    //     console.log(res)
    //     app.ports.readResource.send(res)
    // });
}

startElm();
