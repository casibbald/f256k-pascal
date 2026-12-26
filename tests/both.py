"""One program, put to the real Turbo Pascal and to ours.  Where Turbo Pascal is: originals/turbo, or what TURBO says."""
import os,sys
R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..'); sys.path[:0]=[R+'/tools',R+'/tests']
import turbo,pas
TP=os.environ.get('TURBO') or R+'/originals/turbo'
if not os.path.exists(TP+'/TURBO.COM'): print('No Turbo Pascal in originals/turbo: nothing to compare with.'); sys.exit(0)
def real(source,keys='',limit=700_000_000):
    try: return turbo.ask(TP,source,keys,True,limit)
    except RuntimeError as e: return 'no answer: '+str(e)[-80:]
