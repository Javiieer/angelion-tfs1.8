#!/usr/bin/env python3
import struct
import unittest
from convert_otbm_clientid import esc, nodes, tileslots, walk

def construct(t,p=b'',children=()):
    return bytes((254,t))+esc(p)+b''.join(children)+b'\xff'

def fixture(item_id):
    i=struct.pack('<H',item_id)
    attrs=b'\x04\xff\x00\x05\xfe\x01\x08\x01\x02\x03\x04\x07'
    item=construct(6,i+attrs,[construct(6,i+b'\x0f\x02')])
    tile=construct(5,b'\x03\x04\x03\x01\x00\x00\x00\x09'+i,[item])
    house=construct(14,b'\x02\x01\x39\x00\x00\x00\x09'+i)
    area=construct(4,struct.pack('<HHB',32000,32000,7),[tile,house])
    town=construct(13,b'\x01\x00\x00\x00\x02\x00XY\x03\x04\x05\x06\x07')
    return b'OTBM'+construct(0,b'\x02'+bytes(15),[construct(2,b'', [area,construct(12,b'',[town])])])

class ConverterTest(unittest.TestCase):
    def test_preserves_all_non_item_id_bytes(self):
        old_id,client_id=509,766 # both require OTB escapes
        old=fixture(old_id)
        report,converted=walk(old,{old_id:(client_id,0,0)},{client_id:(client_id,0,0)},True)
        self.assertEqual(report['converted_references'],4)
        self.assertEqual(converted,fixture(client_id))
    def test_reports_missing_and_coordinates(self):
        report,_=walk(fixture(123),{123:(222,0,0)},{},False)
        self.assertEqual(report['unmapped'][0]['count'],4)
        self.assertEqual(report['unmapped'][0]['first_tile'],(32003,32004,7))
    def test_bad_tile_attr_rejected(self):
        with self.assertRaisesRegex(ValueError,'tile attr'):
            list(tileslots(5,b'\x00\x00\xfe'))
    def test_bad_node_rejected(self):
        with self.assertRaisesRegex(ValueError,'incomplete'):
            list(nodes(fixture(123)[:-1]))

if __name__=='__main__':
    unittest.main()
