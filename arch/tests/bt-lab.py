#!/usr/bin/env python3
"""bt-lab.py: a simulated Bluetooth adapter (hci_vhci) and simulated devices for tests/bt.sh. Root, in a dev VM.
Needs: modprobe hci_vhci; python3 -m venv /root/bv && /root/bv/bin/pip install bumble      run: /root/bv/bin/python bt-lab.py
Devices: Lab Headphones (no code), Lab Phone (compare a code), Lab Keyboard (the computer shows a code; what "the person" types on the
keyboard is read from /run/bt-lab/typed), Lab Meter (the device shows a code, written to /run/bt-lab/shown), Lab Refuses."""
import asyncio, pathlib
from bumble.controller import Controller
from bumble.core import AdvertisingData, PhysicalTransport
from bumble.device import Device
from bumble.hci import Address, LeFeatureMask
from bumble.host import Host
from bumble.link import LocalLink
from bumble.pairing import PairingConfig, PairingDelegate
from bumble.transport import open_transport
from bumble.transport.common import AsyncPipeSink
IO = PairingDelegate.IoCapability
D = pathlib.Path('/run/bt-lab'); D.mkdir(exist_ok=True)

class Link(LocalLink):
    # bumble 0.0.236 labels data with the sender's random address even when the connection uses the public one
    def send_acl_data(self, sender, destination, transport, data):
        if transport != PhysicalTransport.LE: return super().send_acl_data(sender, destination, transport, data)
        me = sender.le_connections[destination].self_address if destination in sender.le_connections else sender.random_address
        for c in self.controllers:
            if me in c.le_connections and c.le_connections[me].self_address == destination:
                asyncio.get_running_loop().call_soon(c.on_link_acl_data, me, transport, data); return

class Person(PairingDelegate):
    def __init__(self, io, refuse=False): super().__init__(io_capability=io); self.refuse = refuse
    async def accept(self): return not self.refuse
    async def confirm(self, auto=False): return not self.refuse
    async def compare_numbers(self, number, digits): (D / 'shown').write_text(f'{number:0{digits}}'); return True
    async def display_number(self, number, digits): (D / 'shown').write_text(f'{number:0{digits}}')
    async def get_number(self):
        f = D / 'typed'; f.unlink(missing_ok=True)
        for _ in range(300):
            if f.exists() and (t := f.read_text().strip()): return int(t)
            await asyncio.sleep(0.1)

async def main():
    link = Link()
    async with await open_transport('vhci') as t:
        # it claims LL Privacy and extended advertising, but answers with the events of a plain controller: Linux would wait forever
        pc = Controller('computer', host_source=t.source, host_sink=t.sink, link=link, public_address='F0:F1:F2:00:00:01')
        pc.le_features &= ~(LeFeatureMask.LL_PRIVACY | LeFeatureMask.LE_EXTENDED_ADVERTISING | LeFeatureMask.LE_PERIODIC_ADVERTISING)
        keep = [pc]
        for i, (name, io, look, refuse) in enumerate((('Lab Headphones', IO.NO_OUTPUT_NO_INPUT, 0x0942, False), ('Lab Phone', IO.DISPLAY_OUTPUT_AND_YES_NO_INPUT, 0x0040, False),
                ('Lab Keyboard', IO.KEYBOARD_INPUT_ONLY, 0x03C1, False), ('Lab Meter', IO.DISPLAY_OUTPUT_ONLY, 0x0300, False), ('Lab Refuses', IO.NO_OUTPUT_NO_INPUT, 0x0300, True))):
            c = Controller(name, link=link); a = Address(f'C{i}:F2:F3:F4:F5:F6'); h = Host(); h.controller = c; c.host = AsyncPipeSink(h)
            d = Device(name=name, address=a, host=h)
            d.pairing_config_factory = lambda _, io=io, refuse=refuse: PairingConfig(sc=True, mitm=io != IO.NO_OUTPUT_NO_INPUT, bonding=True, delegate=Person(io, refuse))
            d.advertising_data = bytes(AdvertisingData([(AdvertisingData.FLAGS, bytes([6])), (AdvertisingData.APPEARANCE, look.to_bytes(2, 'little')), (AdvertisingData.COMPLETE_LOCAL_NAME, name.encode())]))
            await d.power_on(); await d.start_advertising(auto_restart=True); keep.append(d)
        print('ready', flush=True); await asyncio.get_running_loop().create_future()
asyncio.run(main())
