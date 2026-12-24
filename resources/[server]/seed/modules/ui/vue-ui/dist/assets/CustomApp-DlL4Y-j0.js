import{$d as e,Ef as t,Zf as n,_d as r,dd as i,fd as a,lp as o,of as s,vd as c,zf as l}from"./index-Dth1_32w.js";import{B as u,R as d,a as f,h as p,n as m,o as h,s as g,t as _}from"./VoiceListener-C6p8NyV8.js";import{Xa as v,Ya as y}from"./PhoneInterface-D54ejsjf.js";import{r as b}from"./GameRender-BzW4zRiS.js";import{a as x,o as S,r as C,s as w}from"./mapConfig-CnjOnRO3.js";var T=`if (!globalThis.componentsLoaded) {
    globalThis.componentsLoaded = true;

    globalThis.fetchNui = async (event, data, scriptName) => {
        scriptName = scriptName || globalThis.resourceName;

        if (scriptName !== globalThis.resourceName) {
            console.warn(\`The app \${appName} (\${globalThis.resourceName}) is fetching from another resource (\${scriptName}), this will soon be blocked by FiveM. Read more: https://forum.cfx.re/t/5261145\`);
        }

        try {
            const response = await fetch(\`https://\${scriptName}/\${event}\`, {
                method: 'post',
                body: JSON.stringify(data)
            });

            if (!response.ok) throw new Error(\`\${response.status} - \${response.statusText}\`);

            return await response.json();
        } catch (err) {
            console.error(\`Error fetching \${event} from \${scriptName}\`, err);
        }
    };

    function onNuiEvent(eventName, cb) {
        window.addEventListener('message', (event) => {
            if (event.data?.action === eventName) {
                cb(event.data.data);
            }
        });
    }

    globalThis.useNuiEvent = onNuiEvent;

    let currentPopUpInputCb = null;
    let popUpInputHandlers = [];

    function setPopUp(data) {
        currentPopUpInputCb = null;
        popUpInputHandlers = [];

        if (!data?.buttons) return;

        for (let i = 0; i < data.buttons.length; i++) {
            if (data.buttons[i].cb) data.buttons[i].callbackId = i;
        }

        if (data.inputs) {
            for (let i = 0; i < data.inputs.length; i++) {
                if (data.inputs[i].onChange) {
                    popUpInputHandlers[i] = data.inputs[i].onChange;
                    data.inputs[i].onChange = true;
                }
            }
        } else if (data.input?.onChange) {
            popUpInputHandlers[0] = data.input.onChange;
            currentPopUpInputCb = data.input.onChange;
            data.input.onChange = true;
        }

        globalThis.components.fetchPhone('SetPopUp', data).then((buttonId) => {
            if (!data.buttons[buttonId]?.cb) return;
            data.buttons[buttonId].cb();
        });
    }

    function setContextMenu(data) {
        if (!data?.buttons) return;

        for (let i = 0; i < data.buttons.length; i++) {
            if (data.buttons[i].cb) data.buttons[i].callbackId = i;
        }

        globalThis.components.fetchPhone('SetContextMenu', data).then((buttonId) => {
            if (!data.buttons[buttonId]?.cb) return;
            data.buttons[buttonId].cb();
        });
    }

    function setContactModal(number) {
        if (!number) return;

        globalThis.components.fetchPhone('SetContactModal', number);
    }

    function useComponent(cb, data) {
        if (!cb || !data?.component) return;

        globalThis.components
            .fetchPhone('ShowComponent', data)
            .then((data) => {
                cb(data);
            })
            .catch((err) => {
                console.log(err);
                cb(null);
            });
    }

    function selectGallery(data) {
        useComponent(data.cb, { ...data, component: 'gallery' });
    }

    function selectGIF(cb) {
        useComponent(cb, { component: 'gif' });
    }

    function selectEmoji(cb) {
        useComponent(cb, { component: 'emoji' });
    }

    function useCamera(cb, data) {
        useComponent(cb, { ...data, component: 'camera' });
    }

    function colorPicker(cb, data) {
        useComponent(cb, { ...data, customApp: true, component: 'colorpicker' });
    }

    function contactSelector(cb, data) {
        useComponent(cb, { ...data, component: 'contactselector' });
    }

    function getSettings() {
        return globalThis.components.fetchPhone('GetSettings');
    }

    function sendNotification(data) {
        data.app = globalThis.appIdentifier;
        if (!data?.title && !data?.content) return console.log('Invalid notification data');
        globalThis.components.fetchPhone('SendNotification', data);
    }

    let settingsListeners = [];

    function onSettingsChange(cb) {
        if (!cb) return;

        settingsListeners.push(cb);
    }

    function removeSettingsChangeListener(cb) {
        settingsListeners = settingsListeners.filter((listener) => listener !== cb);
    }

    globalThis.addEventListener('message', (event) => {
        const data = event.data;
        const type = data.type;

        if (type === 'settingsUpdated') {
            settingsListeners.forEach((cb) => cb(data.settings));
        } else if (type === 'popUpInputChanged') {
            if (typeof data.index === 'number' && popUpInputHandlers[data.index]) {
                popUpInputHandlers[data.index](data.value);
            } else if (currentPopUpInputCb) {
                currentPopUpInputCb(data.value);
            }
        }
    });

    function toggleInput(toggle) {
        globalThis.components.fetchPhone('toggleInput', toggle);
    }

    let addedHandlers = [];

    function refreshInputs(inputs) {
        inputs.forEach((input) => {
            if (input.type === 'range') return;
            if (addedHandlers.includes(input)) return console.log('already added handler for', input);

            input.addEventListener('focus', () => toggleInput(true));
            input.addEventListener('blur', () => toggleInput(false));
        });
    }

    refreshInputs(document.querySelectorAll('input, textarea'));

    const observer = new MutationObserver((mutations) => {
        mutations.forEach((mutation) => {
            mutation.addedNodes.forEach((node) => {
                if (node.childNodes.length > 0) refreshInputs(node.querySelectorAll('input, textarea'));
                if (node.tagName === 'INPUT' || node.tagName === 'TEXTAREA') refreshInputs([node]);
            });
        });
    });

    observer.observe(document.body, { childList: true, subtree: true });

    function createCall(data) {
        globalThis.components.fetchPhone('CreateCall', data);
    }

    globalThis.SetPopUp = setPopUp;
    globalThis.SetContextMenu = setContextMenu;
    globalThis.SetContactModal = setContactModal;
    globalThis.UseComponent = useComponent;
    globalThis.SelectGallery = selectGallery;
    globalThis.SelectGIF = selectGIF;
    globalThis.SelectEmoji = selectEmoji;
    globalThis.GetSettings = getSettings;
    globalThis.SendNotification = sendNotification;
    globalThis.OnSettingsChange = onSettingsChange;

    setTimeout(() => {
        globalThis.postMessage('componentsLoaded', '*');
    }, 250);
}
`,E=new URL(`leaflet-C6bVGNBE.js`,import.meta.url).href,D=``+new URL(`leaflet-C0f4sW2x.css`,import.meta.url).href,O=`data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAABkAAAApCAYAAADAk4LOAAAFgUlEQVR4Aa1XA5BjWRTN2oW17d3YaZtr2962HUzbDNpjszW24mRt28p47v7zq/bXZtrp/lWnXr337j3nPCe85NcypgSFdugCpW5YoDAMRaIMqRi6aKq5E3YqDQO3qAwjVWrD8Ncq/RBpykd8oZUb/kaJutow8r1aP9II0WmLKLIsJyv1w/kqw9Ch2MYdB++12Onxee/QMwvf4/Dk/Lfp/i4nxTXtOoQ4pW5Aj7wpici1A9erdAN2OH64x8OSP9j3Ft3b7aWkTg/Fm91siTra0f9on5sQr9INejH6CUUUpavjFNq1B+Oadhxmnfa8RfEmN8VNAsQhPqF55xHkMzz3jSmChWU6f7/XZKNH+9+hBLOHYozuKQPxyMPUKkrX/K0uWnfFaJGS1QPRtZsOPtr3NsW0uyh6NNCOkU3Yz+bXbT3I8G3xE5EXLXtCXbbqwCO9zPQYPRTZ5vIDXD7U+w7rFDEoUUf7ibHIR4y6bLVPXrz8JVZEql13trxwue/uDivd3fkWRbS6/IA2bID4uk0UpF1N8qLlbBlXs4Ee7HLTfV1j54APvODnSfOWBqtKVvjgLKzF5YdEk5ewRkGlK0i33Eofffc7HT56jD7/6U+qH3Cx7SBLNntH5YIPvODnyfIXZYRVDPqgHtLs5ABHD3YzLuespb7t79FY34DjMwrVrcTuwlT55YMPvOBnRrJ4VXTdNnYug5ucHLBjEpt30701A3Ts+HEa73u6dT3FNWwflY86eMHPk+Yu+i6pzUpRrW7SNDg5JHR4KapmM5Wv2E8Tfcb1HoqqHMHU+uWDD7zg54mz5/2BSnizi9T1Dg4QQXLToGNCkb6tb1NU+QAlGr1++eADrzhn/u8Q2YZhQVlZ5+CAOtqfbhmaUCS1ezNFVm2imDbPmPng5wmz+gwh+oHDce0eUtQ6OGDIyR0uUhUsoO3vfDmmgOezH0mZN59x7MBi++WDL1g/eEiU3avlidO671bkLfwbw5XV2P8Pzo0ydy4t2/0eu33xYSOMOD8hTf4CrBtGMSoXfPLchX+J0ruSePw3LZeK0juPJbYzrhkH0io7B3k164hiGvawhOKMLkrQLyVpZg8rHFW7E2uHOL888IBPlNZ1FPzstSJM694fWr6RwpvcJK60+0HCILTBzZLFNdtAzJaohze60T8qBzyh5ZuOg5e7uwQppofEmf2++DYvmySqGBuKaicF1blQjhuHdvCIMvp8whTTfZzI7RldpwtSzL+F1+wkdZ2TBOW2gIF88PBTzD/gpeREAMEbxnJcaJHNHrpzji0gQCS6hdkEeYt9DF/2qPcEC8RM28Hwmr3sdNyht00byAut2k3gufWNtgtOEOFGUwcXWNDbdNbpgBGxEvKkOQsxivJx33iow0Vw5S6SVTrpVq11ysA2Rp7gTfPfktc6zhtXBBC+adRLshf6sG2RfHPZ5EAc4sVZ83yCN00Fk/4kggu40ZTvIEm5g24qtU4KjBrx/BTTH8ifVASAG7gKrnWxJDcU7x8X6Ecczhm3o6YicvsLXWfh3Ch1W0k8x0nXF+0fFxgt4phz8QvypiwCCFKMqXCnqXExjq10beH+UUA7+nG6mdG/Pu0f3LgFcGrl2s0kNNjpmoJ9o4B29CMO8dMT4Q5ox8uitF6fqsrJOr8qnwNbRzv6hSnG5wP+64C7h9lp30hKNtKdWjtdkbuPA19nJ7Tz3zR/ibgARbhb4AlhavcBebmTHcFl2fvYEnW0ox9xMxKBS8btJ+KiEbq9zA4RthQXDhPa0T9TEe69gWupwc6uBUphquXgf+/FrIjweHQS4/pduMe5ERUMHUd9xv8ZR98CxkS4F2n3EUrUZ10EYNw7BWm9x1GiPssi3GgiGRDKWRYZfXlON+dfNbM+GgIwYdwAAAAASUVORK5CYII=`,k=`data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAADIAAABSCAMAAAAhFXfZAAAC91BMVEVMaXEzeak2f7I4g7g3g7cua5gzeKg8hJo3grY4g7c3grU0gLI2frE0daAubJc2gbQwd6QzeKk2gLMtd5sxdKIua5g1frA2f7IydaM0e6w2fq41fK01eqo3grgubJgta5cxdKI1f7AydaQydaMxc6EubJgvbJkwcZ4ubZkwcJwubZgubJcydqUydKIxapgubJctbJcubZcubJcvbJYubJcvbZkubJctbJctbZcubJg2f7AubJcrbZcubJcubJcua5g3grY0fq8ubJcubJdEkdEwhsw6i88vhswuhcsuhMtBjMgthMsrg8srgss6is8qgcs8i9A9iMYtg8spgcoogMo7hcMngMonf8olfso4gr8kfck5iM8jfMk4iM8he8k1fro7itAgesk2hs8eecgzfLcofssdeMg0hc4cd8g2hcsxeLQbdsgZdcgxeLImfcszhM0vda4xgckzhM4xg84wf8Yxgs4udKsvfcQucqhUndROmdM1fK0wcZ8vb5w0eqpQm9MzeKhXoNVcpdYydKNWn9VZotVKltJFjsIwcJ1Rms9OlslLmtH///8+kc9epdYzd6dbo9VHkMM2f7FHmNBClM8ydqVcpNY9hro3gLM9hLczealQmcw3fa46f7A8gLMxc6I3eagyc6FIldJMl9JSnNRSntNNl9JPnNJFi75UnM9ZodVKksg8kM45jc09e6ZHltFBk883gbRBh7pDk9EwcaBzn784g7dKkcY2i81Om9M7j85Llc81is09g7Q4grY/j9A0eqxKmdFFltBEjcXf6fFImdBCiLxJl9FGlNFBi78yiMxVndEvbpo6js74+vx+psPP3+o/ks5HkcpGmNCjwdZCkNDM3ehYoNJEls+lxNkxh8xHks0+jdC1zd5Lg6r+/v/H2ufz9/o3jM3t8/edvdM/k89Th61OiLBSjbZklbaTt9BfptdjmL1AicBHj8hGk9FAgK1dkLNTjLRekrdClc/k7fM0icy0y9tgp9c4jc2NtM9Dlc8zicxeXZn3AAAAQ3RSTlMAHDdTb4yPA+LtnEQmC4L2EmHqB7XA0d0sr478x4/Yd5i1zOfyPkf1sLVq4Nh3FvjxopQ2/STNuFzUwFIwxKaejILpIBEV9wAABhVJREFUeF6s1NdyFEcYBeBeoQIhRAkLlRDGrhIgY3BJL8CVeKzuyXFzzjkn5ZxzzuScg3PO8cKzu70JkO0LfxdTU//pM9vTu7Xgf6KqOVTb9X7toRrVEfBf1HTVjZccrT/2by1VV928Yty9ZbVuucdz90frG8DBjl9pVApbOstvmMuvVgaNXSfAAd6pGxpy6yxf5ph43pS/4f3uoaGm2rdu72S9xzOvMymkZFq/ptDrk90mhW7e4zl7HLzhxGWPR20xmSxJ/VqldG5m9XhaVOA1DadsNh3Pu5L2N6QtPO/32JpqQBVVk20oy/Pi2s23WEvyfHbe1thadVQttvm7Llf65gGmXK67XtupyoM7HQhmXdLS8oGWJNeOJ3C5fG5XCEJnkez3/oFdsvgJ4l2ANZwhrJKk/7OSXa+3Vw2WJMlKnGkobouYk6T0TyX30klOUnTD9HJ5qpckL3EW/w4XF3Xd0FGywXUrstrclVsqz5Pd/sXFYyDnPdrLcQODmGOK47IZb4CmibmMn+MYRzFZ5jg33ZL/EJrWcszHmANy3ARBK/IXtciJy8VsitPSdE3uuHxzougojcUdr8/32atnz/ev3f/K5wtpxUTpcaI45zusVDpYtZi+jg0oU9b3x74h7+n9ABvYEZeKaVq0sh0AtLKsFtqNBdeT0MrSzwwlq9+x6xAO4tgOtSzbCjrNQQiNvQUbUEubvzBUeGw26yDCsRHCoLkTHDa7IdOLIThs/gHvChszh2CimE8peRs47cxANI0lYNB5y1DljpOF0IhzBDPOZnDOqYYbeGKECbPzWnXludPphw5c2YBq5zlwXphIbO4VDCZ0gnPfUO1TwZoYwAs2ExPCedAu9DAjfQUjzITQb3jNj0KG2Sgt6BHaQUdYzWz+XmBktOHwanXjaSTcwwziBcuMOtwBmqPrTOxFQR/DRKKPqyur0aiW6cULYsx6tBm0jXpR/AUWR6HRq9WVW6MRhIq5jLyjbaCTDCijyYJNpCajdyobP/eTw0iexBAKkJ3gA5KcQb2zBXsIBckn+xVv8jkZSaEFHE+jFEleAEfayRU0MouNoBmB/L50Ai/HSLIHxcrpCvnhSQAuakKp2C/YbCylJjXRVy/z3+Kv/RrNcCo+WUzlVEhzKffnTQnxeN9fWF88fiNCUdSTsaufaChKWInHeysygfpIqagoakW+vV20J8uyl6TyNKEZWV4oRSPyCkWpgOLSbkCObT8o2r6tlG58HQquf6O0v50tB7JM7F4EORd2dx/K0w/KHsVkLPaoYrwgP/y7krr3SSMA4zj+OBgmjYkxcdIJQyQRKgg2viX9Hddi9UBb29LrKR7CVVEEEXWojUkXNyfTNDE14W9gbHJNuhjDettN3ZvbOvdOqCD3Jp/9l+/wJE+9PkYGjx/fqkys3S2rMozM/o2106rfMUINo6hVqz+eu/hd1c4xTg0TAfy5kV+4UG6+IthHTU9woWmxuKNbTfuCSfovBCxq7EtHqvYL4Sm6F8GVxsSXHMQ07TOi1DKtZxjWaaIyi4CXWjxPccUw8WVbMYY5wxC1mzEyXMJWkllpRloi+Kkoq69sxBTlElF6aAxYUbjXNlhlDZilDnM4U5SlN5biRsRHnbx3mbeWjEh4mEyiuJDl5XcWVmX5GvNkFgLWZM5qwsop4/AWfLhU1cR7k1VVvcYCWRkOI6Xy5gmnphCYIkvzuNYzHzosq2oNk2RtSs8khfUOfHIDgR6ysYBaMpl4uEgk2U/oJTs9AaTSwma7dT69geAE2ZpEjUsn2ieJNHeKfrI3EcAGJ2ZaNgVuC8EBctCLc57P5u5led6IOBkIYkuQMrmmjChs4VkfOerHqSBkPzZlhe06RslZ3zMjk2sscqKwY0RcjKK+LWbzd7KiHhkncs/siFJ+V5eXxD34B8nVuJEpGJNmxN2gH3vSvp7J70tF+D1Ej8qUJD1TkErAND2GZwTFg/LubvmgiBG3SOvdlsqFQrkEzJCL1rstlnVFROixZoDDSuXQFHESwVGlcuQcMb/b42NgjLowh5MTDFE3vNB5qStRIErdCQEh6pLPR92anSUb/wAIhldAaDMpGgAAAABJRU5ErkJggg==`,A=`data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAACkAAAApCAQAAAACach9AAACMUlEQVR4Ae3ShY7jQBAE0Aoz/f9/HTMzhg1zrdKUrJbdx+Kd2nD8VNudfsL/Th///dyQN2TH6f3y/BGpC379rV+S+qqetBOxImNQXL8JCAr2V4iMQXHGNJxeCfZXhSRBcQMfvkOWUdtfzlLgAENmZDcmo2TVmt8OSM2eXxBp3DjHSMFutqS7SbmemzBiR+xpKCNUIRkdkkYxhAkyGoBvyQFEJEefwSmmvBfJuJ6aKqKWnAkvGZOaZXTUgFqYULWNSHUckZuR1HIIimUExutRxwzOLROIG4vKmCKQt364mIlhSyzAf1m9lHZHJZrlAOMMztRRiKimp/rpdJDc9Awry5xTZCte7FHtuS8wJgeYGrex28xNTd086Dik7vUMscQOa8y4DoGtCCSkAKlNwpgNtphjrC6MIHUkR6YWxxs6Sc5xqn222mmCRFzIt8lEdKx+ikCtg91qS2WpwVfBelJCiQJwvzixfI9cxZQWgiSJelKnwBElKYtDOb2MFbhmUigbReQBV0Cg4+qMXSxXSyGUn4UbF8l+7qdSGnTC0XLCmahIgUHLhLOhpVCtw4CzYXvLQWQbJNmxoCsOKAxSgBJno75avolkRw8iIAFcsdc02e9iyCd8tHwmeSSoKTowIgvscSGZUOA7PuCN5b2BX9mQM7S0wYhMNU74zgsPBj3HU7wguAfnxxjFQGBE6pwN+GjME9zHY7zGp8wVxMShYX9NXvEWD3HbwJf4giO4CFIQxXScH1/TM+04kkBiAAAAAElFTkSuQmCC`,j=()=>{let e=S(),t=(t,n,r)=>({...e[t],label:n,zoom:{default:e[t].defaultZoom,min:r,max:6},styles:x});return{order:[`losSantos`,`cayoPerico`],maps:{losSantos:t(`losSantos`,`Los Santos`,2),cayoPerico:t(`cayoPerico`,`Cayo Perico`,0)}}},M=`phone-leaflet-style`,N=`phone-leaflet-patch-style`,P=`phone-leaflet-script`,F=new URL(D,import.meta.url).href,I=new URL(E,import.meta.url).href,L={iconUrl:new URL(O,import.meta.url).href,iconRetinaUrl:new URL(k,import.meta.url).href,shadowUrl:new URL(A,import.meta.url).href};function R(e){return Array.isArray(e)&&e.length===2&&typeof e[0]==`number`&&typeof e[1]==`number`}function z(e){return!!e&&typeof e==`object`&&typeof e.x==`number`&&typeof e.y==`number`}function B(e,t=!1){return R(e)?[e[0],e[1]]:z(e)?t?[e.y,e.x]:[e.x,e.y]:null}function V(e){return e.ownerDocument?.defaultView??window}function H(e){let t=new Set,n=e=>{e&&t.add(e)};n(window),n(e);try{e.parent&&e.parent!==e&&n(e.parent)}catch{}try{e.top&&n(e.top)}catch{}return[...t]}function U(e,t){return e[t]??null}function W(e){if(!e.getElementById(M)){let t=e.createElement(`link`);t.id=M,t.rel=`stylesheet`,t.href=F,(e.head??e.documentElement).appendChild(t)}if(!e.getElementById(N)){let t=e.createElement(`style`);t.id=N,t.textContent=`
						.leaflet-tile-container img.leaflet-tile {
								mix-blend-mode: normal;
						}
				`,(e.head??e.documentElement).appendChild(t)}}function G(e,t){return e.L?Promise.resolve(e.L):(e.__phoneLeafletLoader||=new Promise((n,r)=>{W(t);let i=t.getElementById(P),a=()=>{e.L?(e.L.Icon.Default.imagePath=``,e.L.Icon.Default.mergeOptions(L),n(e.L)):(e.__phoneLeafletLoader=void 0,r(Error(`Leaflet loaded without exposing window.L`)))},o=()=>{e.__phoneLeafletLoader=void 0,r(Error(`Failed to load Leaflet assets`))};if(i){i.addEventListener(`load`,a,{once:!0}),i.addEventListener(`error`,o,{once:!0});return}let s=t.createElement(`script`);s.id=P,s.src=I,s.async=!0,s.addEventListener(`load`,a,{once:!0}),s.addEventListener(`error`,o,{once:!0}),(t.head??t.documentElement).appendChild(s)}),e.__phoneLeafletLoader)}function K(e){if(!Array.isArray(e)||e.length===0)return j();let t={},n=[];return e.forEach((e,r)=>{if(!R(e.resolution)||!R(e.topLeft)||!R(e.bottomRight)||typeof e.url!=`string`)return;let i=`customMap${r}`,a=B(e.center,!0)??[0,0],o={default:typeof e.zoom?.default==`number`?e.zoom.default:3,min:typeof e.zoom?.min==`number`?e.zoom.min:0,max:typeof e.zoom?.max==`number`?e.zoom.max:6};n.push(i),t[i]={label:e.label||i,image:e.resolution,topLeft:e.topLeft,bottomRight:e.bottomRight,tileServer:e.url,defaultCenter:a,defaultZoom:o.default,zoom:o,styles:Array.isArray(e.styles)&&e.styles.length>0?e.styles:x}}),n.length===0?j():{order:n,maps:t}}var q=class{container;ownerDocument;ownerWindow;options;L;map=null;tileLayer=null;locations=[];locationMarkers=new Map;locationCounter=0;selfVisible=!1;selfMarker=null;_onMessage;_resizeObserver=null;_intersectionObserver=null;_destroyed=!1;nuiEventWindows;allowMoving;maps;mapOrder;currentMap;currentStyle=null;ready;currentCoords=null;constructor(e,t){this.container=e,this.ownerDocument=e.ownerDocument??document,this.ownerWindow=V(e),this.options=t||{},this._onMessage=this.onMessage.bind(this),this.nuiEventWindows=H(this.ownerWindow),this.allowMoving=this.options.allowMoving!==!1;let n=K(a.value?.CustomMaps);this.maps=n.maps,this.mapOrder=n.order,this.currentMap=this.mapOrder[0]||`losSantos`,this.ready=this.init()}async init(){this.L=await G(this.ownerWindow,this.ownerDocument),this._destroyed||(this.buildMap(),this.setupObservers(),this.nuiEventWindows.forEach(e=>{e.addEventListener(`message`,this._onMessage)}))}refreshLayout(){if(!this.map||typeof this.map.invalidateSize!=`function`)return;let e=()=>this.map?.invalidateSize(!1);e(),this.ownerWindow.setTimeout(e,60),this.ownerWindow.setTimeout(e,180),this.ownerWindow.setTimeout(e,320)}setupObservers(){let e=U(this.ownerWindow,`ResizeObserver`);e&&!this._resizeObserver&&(this._resizeObserver=new e(()=>{this.refreshLayout()}),this._resizeObserver.observe(this.container));let t=U(this.ownerWindow,`IntersectionObserver`);t&&!this._intersectionObserver&&(this._intersectionObserver=new t(e=>{e.forEach(e=>{e.isIntersecting&&this.refreshLayout()})},{threshold:[0,.05,.25]}),this._intersectionObserver.observe(this.container))}getZoomSettings(e,t){let n=e.zoom.min??0,r=e.zoom.max??t._maxZoom??6,i=e.zoom.default??3,a=typeof this.options.minZoom==`number`?this.options.minZoom:n,o=typeof this.options.maxZoom==`number`?this.options.maxZoom:r,s=typeof this.options.defaultZoom==`number`?this.options.defaultZoom:i;return o<a&&([a,o]=[o,a]),s=Math.min(Math.max(s,a),o),{minZoom:a,maxZoom:o,defaultZoom:s}}getInitialCenter(e){return B(this.options.center,!0)??e.defaultCenter??[0,0]}normalizePosition(e){return B(e,!0)}buildMap(){if(!this.L)return;let e=this.maps[this.currentMap];if(!e)return;this.currentStyle=this.getStyles()[0]??null;let t=C(this.L,e),n=w(e),r=this.getZoomSettings(e,t);this.map=this.L.map(this.container,{crs:t,center:this.getInitialCenter(e),zoom:r.defaultZoom,minZoom:r.minZoom,maxZoom:r.maxZoom,maxBounds:n,maxBoundsViscosity:.95,dragging:this.allowMoving,zoomControl:!1,attributionControl:!1}),this.tileLayer=null,this.currentStyle?this.setStyle(this.currentStyle):e.tileServer&&(this.tileLayer=this.L.tileLayer(e.tileServer,{noWrap:!0,minZoom:r.minZoom,maxZoom:r.maxZoom}),this.tileLayer.addTo(this.map)),this.selfMarker=null,this.renderAllLocations(),this.updateSelfMarker(),this.refreshLayout()}setZoom(e){if(typeof e!=`number`||Number.isNaN(e))return!1;if(!this.map)return this.options.defaultZoom=e,!0;let t=typeof this.map.getMinZoom==`function`?this.map.getMinZoom():0,n=typeof this.map.getMaxZoom==`function`?this.map.getMaxZoom():22,r=Math.min(Math.max(e,t),n);return this.map.setZoom(r),!0}getZoom(){return!this.map||typeof this.map.getZoom!=`function`?typeof this.options.defaultZoom==`number`&&!Number.isNaN(this.options.defaultZoom)?this.options.defaultZoom:null:this.map.getZoom()}setPosition(e,t){let n=this.normalizePosition(e);if(!n)return!1;if(!this.map)return this.options.center=n,typeof t==`number`&&!Number.isNaN(t)&&(this.options.defaultZoom=t),!0;let r=this.getZoom()??this.map.getZoom();if(typeof t==`number`&&!Number.isNaN(t)){let e=typeof this.map.getMinZoom==`function`?this.map.getMinZoom():0,n=typeof this.map.getMaxZoom==`function`?this.map.getMaxZoom():22;r=Math.min(Math.max(t,e),n)}return this.map.setView(n,r),!0}onMessage(e){let t=e?.data,n=t?.action||t?.type,r=t?.data||t;if(n!==`maps:updateCoords`||!r)return;let i=Number(r.x),a=Number(r.y);Number.isNaN(i)||Number.isNaN(a)||(this.currentCoords={x:i,y:a},this.updateSelfMarker())}getMaps(){return[...this.mapOrder]}setMap(e){let t=typeof e==`string`?e:e?.id;if(!t||!this.maps[t])return!1;if(this.currentMap=t,!this.map||!this.L)return!0;let n=this.getStyles();return this.currentStyle&&!n.includes(this.currentStyle)&&(this.currentStyle=n[0]??null),this.map.remove(),this.map=null,this.tileLayer=null,this.selfMarker=null,this.buildMap(),this.refreshLayout(),!0}cycleMap(){if(!this.mapOrder.length)return null;let e=this.mapOrder.indexOf(this.currentMap),t=e===-1?0:(e+1)%this.mapOrder.length,n=this.mapOrder[t];return this.setMap(n),n}getStyles(){return(this.maps[this.currentMap]?.styles||[]).map(e=>e.name)}setStyle(e){if(!e||!this.getStyles().includes(e))return!1;if(this.currentStyle=e,!this.map||!this.L)return!0;let t=this.maps[this.currentMap];if(!t?.tileServer)return!1;let n=this.getZoomSettings(t,this.map.options.crs);this.tileLayer&&this.map.removeLayer(this.tileLayer);let r=t.tileServer.replace(`{layer}`,e);this.tileLayer=this.L.tileLayer(r,{noWrap:!0,minZoom:n.minZoom,maxZoom:n.maxZoom}),this.tileLayer.addTo(this.map);let i=(t.styles||[]).find(t=>t.name===e);return this.container.style.background=i?.background||`#0d2b4f`,this.refreshLayout(),!0}cycleStyle(){let e=this.getStyles();if(!e.length)return null;let t=e.indexOf(this.currentStyle||``),n=e[t===-1?0:(t+1)%e.length];return this.setStyle(n),n}async setShowSelf(e){if(this.selfVisible=e===!0,this.map||await this.ready,!this.selfVisible){this.selfMarker&&this.map&&this.map.removeLayer(this.selfMarker),this.selfMarker=null,await d(`Maps`,{action:`toggleUpdateCoords`,toggle:!1});return}await d(`Maps`,{action:`toggleUpdateCoords`,toggle:!0});let t=await d(`Maps`,{action:`getCurrentLocation`}),n=Number(t?.x),r=Number(t?.y);!Number.isNaN(n)&&!Number.isNaN(r)&&(this.currentCoords={x:n,y:r}),this.updateSelfMarker()}updateSelfMarker(){if(!this.map||!this.selfVisible||!this.currentCoords||!this.L)return;let e=[this.currentCoords.y,this.currentCoords.x];this.selfMarker?(this.selfMarker.setLatLng(e),this.map.hasLayer(this.selfMarker)||this.selfMarker.addTo(this.map)):this.selfMarker=this.L.circleMarker(e,{radius:6,fillColor:`#2d7cf7`,color:`#ffffff`,weight:2,fillOpacity:1}).addTo(this.map)}addLocation(e){let t=Number(e?.coords?.x),n=Number(e?.coords?.y);if(Number.isNaN(t)||Number.isNaN(n))return null;let r={id:++this.locationCounter,title:e?.title,image:e?.image,coords:{x:t,y:n}};return this.locations.push(r),this.map&&this.renderLocation(r),r}removeLocation(e){let t=typeof e==`number`?e:e?.id;if(!t)return!1;this.locations=this.locations.filter(e=>e.id!==t);let n=this.locationMarkers.get(t);return n&&this.map&&this.map.removeLayer(n),this.locationMarkers.delete(t),!0}renderAllLocations(){this.map&&(this.locationMarkers.forEach(e=>{this.map?.removeLayer(e)}),this.locationMarkers.clear(),this.locations.forEach(e=>this.renderLocation(e)))}renderLocation(e){if(!this.map||!this.L)return;let t=[e.coords.y,e.coords.x],n={};e.image&&(n.icon=this.L.icon({iconUrl:e.image,iconSize:[30,30]}));let r=this.L.marker(t,n).addTo(this.map);if(e.title){let t=this.ownerDocument.createElement(`div`);t.textContent=e.title,r.bindPopup(t)}this.locationMarkers.set(e.id,r)}destroy(){this._destroyed=!0,this.nuiEventWindows.forEach(e=>{e.removeEventListener(`message`,this._onMessage)}),this.setShowSelf(!1),this._resizeObserver?.disconnect(),this._intersectionObserver?.disconnect(),this._resizeObserver=null,this._intersectionObserver=null,this.map&&=(this.map.remove(),null),this.tileLayer=null,this.selfMarker=null}},J=[`src`],Y=e=>t=>e.set(t),X=s({__name:`CustomApp`,props:{appName:{},appData:{},customAppScale:{},theme:{}},setup(s){let x=s,S=n(null),C=()=>{let e=x.appName??`custom-app`;return{createGameRender:e=>{if(!e)return;let t=new b(e),n=setInterval(()=>{e.isConnected&&r.value?.active?.name===x.appName||(clearInterval(n),t.destroy(),u(`info`,`GameRender destroyed`))},500);return t},uploadMedia:v,saveToGallery:y,fetchPhone:d,getCustomMaps:()=>a.value?.CustomMaps??[],setColorPicker:Y(i.ColorPicker),setPopUp:Y(i.PopUp),setContextMenu:Y(i.ContextMenu),setMusicSelector:Y(i.MusicSelector),setContactSelector:Y(i.ContactSelector),setEmojiPickerVisible:Y(i.Emoji),setShareComponent:Y(i.Share),setGifPickerVisible:Y(i.Gif),setGallery:Y(i.Gallery),setFullscreenImage:Y(i.FullscreenImage),setHomeIndicatorVisible:Y(i.IndicatorVisible),getMicrophoneStream:async()=>f(e),releaseMicrophoneStream:()=>{h(e)},listenToNearbyVoices:(t,n)=>{_(e,t,n)},stopListeningToNearbyVoices:()=>{m(e)},GameMap:q}};g(`customApp:sendMessage`,e=>{let t=S.value;!t||x.appName!==e.identifier&&e.identifier!==`any`||(t.contentWindow?.postMessage(e.message,`*`),u(`info`,`Received message from custom app`,e))}),l(()=>x.theme,e=>S.value?.contentDocument?.body?.setAttribute(`data-theme`,e??`light`));let w=()=>x.appData.ui.includes(`http`)?x.appData.ui:`https://cfx-nui-${x.appData.ui}`,E=()=>({backfaceVisibility:`visible`,...!x.appData.fixBlur&&{width:`${100/x.customAppScale}%`,height:`${100/x.customAppScale}%`,transform:`scale(${x.customAppScale})`,transformOrigin:`top left`}}),D=e=>{let t=globalThis;t.components=C(),t.formatPhoneNumber=p,t.settings=c.Settings.value,t.setApp=e=>{typeof e==`string`?r.patch({active:{name:e}}):r.patch({active:{name:e?.name,data:e?.data}})};let n=e.currentTarget?.contentDocument;n?.documentElement&&(Object.assign(n.documentElement.style,{height:`100%`,width:`100%`,padding:`0`,margin:`0`}),x.appData.fixBlur&&(n.documentElement.style.fontSize=`calc((1vh + 1vw) * 1.214)`));let i=n?.body;if(!i)return;if(i.setAttribute(`data-theme`,x.theme??`light`),i.setAttribute(`data-device`,`phone`),Object.assign(i.style,{visibility:`visible`,height:`100%`,width:`100%`,padding:`0`,margin:`0`}),x.appData.resourceName){let e=n.createElement(`script`);e.textContent=`
			globalThis.resourceName = ${JSON.stringify(x.appData.resourceName)};
			globalThis.appName = ${JSON.stringify(x.appData.name)};
			globalThis.appIdentifier = ${JSON.stringify(x.appName)};
			globalThis.formatPhoneNumber = globalThis.parent.formatPhoneNumber;
			globalThis.components = globalThis.parent.components;
			globalThis.setApp = globalThis.parent.setApp;
			globalThis.settings = globalThis.parent.settings;
		`,i.appendChild(e)}let a=n.createElement(`script`);a.textContent=T,i.appendChild(a)};return(n,r)=>(t(),e(`iframe`,{ref_key:`iframeRef`,ref:S,style:o(E()),src:w(),onLoad:D},null,44,J))}});export{X as default};