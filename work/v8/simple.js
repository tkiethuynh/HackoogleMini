var x = {a:1}; var o = {a:2}; var z = {a:3};
function foo(y) { x = y; }
z.b = 1;
for (let i=0;i<20000;i++) foo(o);
x.b = 1;
function bar() { return x.b; }
for (let i=0;i<20000;i++) bar();
var before = bar();
foo(o);
var after = bar();
JSON.stringify({before:String(before), after:String(after), xb:String(x.b), xa:String(x.a)});
