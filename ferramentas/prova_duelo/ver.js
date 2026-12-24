const {chromium}=require('playwright'),http=require('http'),fs=require('fs'),path=require('path');const R=process.argv[2];
const T={'.html':'text/html','.js':'text/javascript','.wasm':'application/wasm'};
http.createServer((q,r)=>{const f=path.join(R,q.url==='/'?'index.html':q.url.split('?')[0]);if(!fs.existsSync(f)){r.writeHead(404);return r.end()}
r.writeHead(200,{'Content-Type':T[path.extname(f)]||'application/octet-stream','Cross-Origin-Opener-Policy':'same-origin','Cross-Origin-Embedder-Policy':'require-corp'});fs.createReadStream(f).pipe(r)}).listen(8124);
(async()=>{const b=await chromium.launch({args:['--use-gl=angle','--use-angle=swiftshader','--enable-unsafe-swiftshader']});const p=await b.newPage();const l=[];
p.on('console',m=>l.push(m.text()));p.on('pageerror',e=>l.push('erro '+e));await p.goto('http://localhost:8124/');
for(let i=0;i<80&&!l.some(x=>x.includes('MARCA GERAL'));i++)await p.waitForTimeout(1000);console.log(l.slice(-8).join('\n'));process.exit(0)})();
