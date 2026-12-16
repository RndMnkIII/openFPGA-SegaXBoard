// SPDX-License-Identifier: GPL-3.0-or-later
// Backup RAM of the Sega X Board as an APF nonvolatile data slot (.sav), 32 KB.
// @RndMnkIII, 2026-12-16.
//
// Load: pocket_ioctl_shim delivers bridge window 4 (0x40000000) as ioctl index 3, which goes
// straight into the nv port of xb_core, as MiSTer does with its NVRAM index.
// Save: the Pocket reads the window when the core is closed. Bridge reads run one word
// behind: the word sampled in a transaction belongs to the address of the previous one. So on
// every bridge_rd the two 16-bit words at that address are fetched in clk_sys and held until
// the next read. The first file byte goes on rd_data[31:24], the same order as the load.
`default_nettype none

module pocket_nvram (
    input  wire        clk_74a,
    input  wire        bridge_rd,
    input  wire [31:0] bridge_addr,
    output wire        hit,             // bridge_addr is in the save window
    output wire [31:0] rd_data,         // settled long before the next transaction samples it

    input  wire        clk_sys,
    input  wire        ioctl_download,
    input  wire [15:0] ioctl_index,
    input  wire        ioctl_wr,
    input  wire [26:0] ioctl_addr,      // byte offset in the file
    input  wire [15:0] ioctl_dout,      // {odd byte, even byte}

    // xb_core backup RAM port
    output wire        nv_download,
    output wire        nv_wr,
    output wire [14:0] nv_addr,         // word address 0..0x3FFF
    output wire [15:0] nv_din,
    input  wire [15:0] nv_dout          // two clk_sys cycles behind nv_addr
);
    assign hit = bridge_addr[31:28] == 4'd4;

    reg [12:0] req_long = 13'd0;        // 32-bit word of the file being read
    reg        req_tgl  = 1'b0;
    always @(posedge clk_74a)
        if (bridge_rd && hit) begin
            req_long <= bridge_addr[14:2];
            req_tgl  <= ~req_tgl;
        end

    (* altera_attribute = "-name SYNCHRONIZER_IDENTIFICATION FORCED" *) reg tgl_s1 = 1'b0;
    reg        tgl_s2 = 1'b0, tgl_s3 = 1'b0;
    reg        busy = 1'b0;
    reg  [1:0] wait_cnt = 2'd0;
    reg [13:0] rd_word = 14'd0;         // 16-bit word on the port
    reg [15:0] first = 16'd0;
    reg [31:0] data = 32'd0;
    always @(posedge clk_sys) begin
        tgl_s1 <= req_tgl; tgl_s2 <= tgl_s1; tgl_s3 <= tgl_s2;
        if (tgl_s3 != tgl_s2) begin
            rd_word  <= {req_long, 1'b0};
            wait_cnt <= 2'd0;
            busy     <= 1'b1;
        end else if (busy) begin
            wait_cnt <= wait_cnt + 2'd1;
            if (wait_cnt == 2'd3) begin
                if (!rd_word[0]) begin
                    first      <= nv_dout;
                    rd_word[0] <= 1'b1;
                end else begin
                    data <= {first[7:0], first[15:8], nv_dout[7:0], nv_dout[15:8]};
                    busy <= 1'b0;
                end
            end
        end
    end
    assign rd_data = data;

    assign nv_download = ioctl_download && ioctl_index == 16'd3;
    assign nv_wr       = nv_download && ioctl_wr && ioctl_addr[26:15] == 12'd0;
    assign nv_din      = ioctl_dout;
    assign nv_addr     = {1'b0, nv_download ? ioctl_addr[14:1] : rd_word};
endmodule

`default_nettype wire
