from pathlib import Path
# Run from the source root after compiling the Quartus project.
rbf = Path('fpga/output_files/ap_core.rbf').read_bytes()
if not rbf:
    raise SystemExit('Empty bitstream')
out = Path('Cores/EmDav.SegaXMulti/bitstream.rbf_r')
out.write_bytes(rbf.translate(bytes(int(f'{i:08b}'[::-1], 2) for i in range(256))))
print(out)
