const __vite__mapDeps=(i,m=__vite__mapDeps,d=(m.f||(m.f=["./src-DaUZMZgu.js","./rolldown-runtime-BLXQ4ufn.js"])))=>i.map(i=>d[i]);
import{jc as e}from"./index-Dth1_32w.js";var t=`phone-audio-buffer-recorder`,n=`
class AudioBufferRecorderProcessor extends AudioWorkletProcessor {
	process(inputs, outputs) {
		const input = inputs[0];
		const output = outputs[0];

		for (const channel of output) {
			channel.fill(0);
		}

		if (!input || input.length === 0) return true;

		const channels = input.map((channel) => channel.slice());

		this.port.postMessage(
			{
				channels,
				sampleRate
			},
			channels.map((channel) => channel.buffer)
		);

		return true;
	}
}

registerProcessor('${t}', AudioBufferRecorderProcessor);
`,r=new WeakSet;async function i(e){if(r.has(e))return;let t=URL.createObjectURL(new Blob([n],{type:`application/javascript`}));try{await e.audioWorklet.addModule(t),r.add(e)}finally{URL.revokeObjectURL(t)}}async function a(e,n){await i(e);let r=new AudioWorkletNode(e,t,{numberOfInputs:1,numberOfOutputs:1,outputChannelCount:[2]});return r.port.onmessage=t=>{let{channels:r,sampleRate:i}=t.data;if(!r.length)return;let a=e.createBuffer(2,r[0].length,i);a.copyToChannel(new Float32Array(r[0]),0),a.copyToChannel(new Float32Array(r[1]??r[0]),1),n(a)},r}var o=null,s=null;function c(){return s??=e(async()=>{let{AudioBufferSource:e,BufferTarget:t,CanvasSource:n,Output:r,StreamTarget:i,WebMOutputFormat:a}=await import(`./src-DaUZMZgu.js`);return{AudioBufferSource:e,BufferTarget:t,CanvasSource:n,Output:r,StreamTarget:i,WebMOutputFormat:a}},__vite__mapDeps([0,1]),import.meta.url).then(({AudioBufferSource:e,BufferTarget:t,CanvasSource:n,Output:r,StreamTarget:i,WebMOutputFormat:a})=>o={AudioBufferSource:e,BufferTarget:t,CanvasSource:n,Output:r,StreamTarget:i,WebMOutputFormat:a})}function l(){return o}export{c as n,a as r,l as t};