// 把 HTML 存成圖片。用法：node shot.mjs <頁面.html> <寬> <高> <倍率> <輸出.png>
import puppeteer from 'puppeteer-core';import path from 'node:path';
const [,,html,w,h,dpr,out]=process.argv;
const b=await puppeteer.launch({executablePath:process.env.CHROME??'/Applications/Google Chrome.app/Contents/MacOS/Google Chrome',headless:true,args:['--force-color-profile=srgb','--allow-file-access-from-files']});
const p=await b.newPage();await p.setViewport({width:+w,height:+h,deviceScaleFactor:+dpr});await p.goto('file://'+path.resolve(html));await p.evaluate(()=>document.fonts.ready);await p.screenshot({path:out});await b.close();
