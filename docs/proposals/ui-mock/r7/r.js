const {chromium}=require('playwright');(async()=>{const b=await chromium.launch();const p=await b.newPage({viewport:{width:640,height:288*8}});
await p.goto('file:///tmp/mk/ui.html');await p.waitForTimeout(500);
for(const id of process.argv.slice(2)){await p.locator('#'+id).screenshot({path:`/tmp/mk/l_${id}.png`,omitBackground:true})}
await b.close()})();
