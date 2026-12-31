"""wells_join.py out.json in.json…: the pieces of tools/wells_fit.tscn into one table"""
import json,sys
d={}
for f in sys.argv[2:]: d.update(json.load(open(f)))
json.dump(dict(sorted(d.items())),open(sys.argv[1],'w'),separators=(',',':')); print(len(d))
