#!/usr/bin/env python3

import boa

FORK_URL = "https://mainnet.infura.io/v3/fe639b3894544364808e392927ae4e74"

boa.fork(FORK_URL)

addrs = ("0xD4416b13d2b3a9aBae7AcD5D6C2BbDBE25686401", "0xF29100983E058B709F3D539b0c765937B804AC15")
registrar = boa.load("src/PortoENSRegistrar.vy", *addrs)
print("Registrar address:", registrar.address)
#addr = "0xb9ca0b44aab31D1Af99172a06cb13Da8b514Bd0A"
addr = "0x624f84783b2f358b250c18aaf82e7d1f8bec25b2"
util = boa.load("src/eip7702_utils.vy")
delegate = util.internal._fetch_delegate(addr)
print(f"Implementation address for {addr}: {delegate}")
res = boa.env.raw_call(delegate).output
print(f"Raw call result: {res}")
is_porto = registrar.internal._checkIsPorto(addr)
print(f"Is {addr} a Porto address? {is_porto}")
