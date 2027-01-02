"""Which machine is it for, and where are its files?  The tools and tests ask here.  The environment's MACHINE says it, as make does; else it is the F256K2.

machines/NAME/ has what belongs to that machine only.  A file of the run-time, or a unit, is looked for there first, and then among those that all share: so a machine can
have its own in place of any of them."""
import os,re,sys
R=os.path.dirname(os.path.dirname(os.path.abspath(__file__))); NAME=os.environ.get('MACHINE') or 'f256k2'; HOME=R+'/machines/'+NAME
if not os.path.exists(HOME+'/machine.mk'): sys.exit(f'{NAME}: machines/{NAME}/machine.mk is not there yet')
sys.path[1:1]=[HOME+'/tools',HOME+'/tests',R+'/tools',R+'/tests']
def said(name): return re.search(r'^'+name+r'\s*:?=\s*(.*)',open(HOME+'/machine.mk').read(),re.M)[1].split()
CPU=said('CPU')[0]; RUN=said('RUN_PARTS')
def run_file(part): return next((p for p in(f'{HOME}/run/{part}.s',f'{R}/src/run/{CPU}/{part}.s') if os.path.exists(p)),None) or sys.exit(part+'.s: no such part of the run-time')
UNITS=[d for d in(HOME+'/units',R+'/units') if os.path.isdir(d)]
def unit(name): return next((p for d in UNITS for p in[d+'/'+name] if os.path.exists(p)),UNITS[-1]+'/'+name)
