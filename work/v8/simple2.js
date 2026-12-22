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
var direct_o_b = o.b;
var keys_o = Object.keys(o).join(',');
var fresh = new Function('return x.b;')();
JSON.stringify({before:String(before), after:String(after), direct_o_b:String(direct_o_b), keys_o:keys_o, fresh:String(fresh), x_is_o:(x===o), xa:String(x.a)});
