"""Use the repository's existing QA handlers once in the opt-in XML profile."""
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile

from lupa.lua55 import LuaRuntime

ROOT = Path(__file__).resolve().parents[1]
PACKAGES = {7: 'qa/poi-thrones', 9: 'qa/trainers', 10: 'qa-rook-lot'}
FOOD = 'scripts/actions/others/food.lua'


def install(port):
    bindings = {}
    for pr, folder in PACKAGES.items():
        base = ROOT / folder / 'data'
        for path in sorted(base.rglob('*.lua')):
            rel = path.relative_to(base).as_posix()
            code = path.read_text('utf-8-sig')
            if rel.startswith('scripts/'):
                def bind(kind, selector, number):
                    key = kind, selector, number
                    if key in bindings:
                        raise ValueError(f'Duplicate QA registration {key} in {rel}')
                    bindings[key] = pr
                vm = LuaRuntime()
                vm.globals().bind_existing = bind
                vm.execute("""
                    local function event(kind)
                        local e = {keys={}}
                        function e:type(value) kind = ({stepin="StepIn",stepout="StepOut"})[value:lower()] end
                        for _,selector in ipairs({"uid","aid"}) do
                            e[selector] = function(self,...)
                                for _,id in ipairs({...}) do table.insert(self.keys,{selector,id}) end
                            end
                        end
                        function e:register()
                            for _,key in ipairs(self.keys) do bind_existing(assert(kind),key[1],key[2]) end
                            return true
                        end
                        return e
                    end
                    function Action() return event("Use") end
                    function MoveEvent() return event() end
                    function Position(x,y,z) return {x=x,y=y,z=z} end
                """)
                vm.execute(code)
            port.output(rel, code)
    # Use the single context hunk from PR 5, without editing the source checkout.
    patch = (ROOT/'qa/food-durations/food-durations.patch').read_text('utf8').splitlines(keepends=True)
    if len([line for line in patch if line.startswith('@@')]) != 1:
        raise ValueError('Expected the original food patch from PR 5')
    hunk = patch[next(i for i,line in enumerate(patch) if line.startswith('@@'))+1:]
    before = ''.join(s[1:] for s in hunk if s.startswith((' ', '-')))
    after = ''.join(s[1:] for s in hunk if s.startswith((' ', '+')))
    food = (port.target/FOOD).read_text('utf8')
    if food.count(before) != 1:
        raise ValueError('Unexpected base food.lua for PR 5')
    port.output(FOOD, food.replace(before, after))
    return bindings


def check(out, events):
    """Run the merged tests against the actual files selected for this overlay."""
    def run(test, *args):
        vm = LuaRuntime()
        vm.globals().arg = vm.table_from([Path(p).as_posix() for p in args])
        vm.execute((ROOT/test).read_text('utf-8-sig'), name=test)

    data = out/'data'
    actions = data/'scripts/actions'
    moves = data/'scripts/movements'
    keys = [(e['kind'],e['selector'],e['number']) for e in events
            if e['status'] in ('RevScript', 'Lote previo','Paquete QA')]
    assert len(keys) == len(set(keys))
    for pr,expected in [(7,15),(9,11),(10,14)]:
        assert sum(e.get('pr') == pr for e in events) == expected
    run('qa/food-durations/test_food.lua', ROOT/'data'/FOOD, data/FOOD)
    run('qa/poi-thrones/test_portal.lua', moves/'angelion_pumin_throne_portal.lua')
    with TemporaryDirectory() as temp, ZipFile(ROOT/'artifacts/datapack-original.zip') as donor:
        source = Path(temp)/'thrones.lua'
        source.write_bytes(donor.read('data/movements/scripts/pitsofinferno/thrones.lua'))
        run('qa/poi-thrones/test_thrones.lua', moves/'angelion_poi_thrones.lua', source)
    run('qa/trainers/test_trainers.lua', data/'monsters/angelion_legacy/alvo.lua',
        moves/'angelion_trainers.lua', actions/'angelion_trainer_doors.lua', ROOT/'qa/trainers/pads.txt')
    run('qa-rook-lot/test.lua', out)
    run('qa-rook-lot/test_vocation_doors.lua', out)
    run('qa-rook-lot/test_premium_bridge.lua', out, ROOT/'data/scripts/movements/others/tiles.lua')
