module tile_store(input wire clk,rst,playing,load,input wire [17:0] dest,input wire [15:0] din,
 output wire busy,input wire [15:0] tile_row,output reg [23:0] row_data,output wire row_wait,
 output wire [16:0] sram_a,inout wire [15:0] sram_dq,output wire sram_we_n,sram_oe_n,sram_lb_n,sram_ub_n);
 reg [3:0] wr=0, rd=0;
 reg [17:0] wa;
 reg [15:0] wd,tag;
 reg [23:0] cache;
 reg valid=0;
 assign busy=wr!=0;
 wire second=wr>5;
 wire [7:0] byte_out=second?wd[15:8]:wd[7:0];
 assign sram_a=busy?{wa[15:1],second,wa[17]}:{tile_row,rd>=4};
 assign sram_dq=busy?{2{byte_out}}:16'hzzzz;
 assign sram_we_n=!(wr==2||wr==3||wr==4||wr==7||wr==8||wr==9);
 assign sram_oe_n=!playing||busy;
 assign sram_lb_n=busy&&wa[16];
 assign sram_ub_n=busy&&!wa[16];
 assign row_wait=playing && (!valid || tag!=tile_row);
 always @(posedge clk) begin
  if(rst) wr<=0;
  else if(load) begin wa<=dest;wd<=din;wr<=1;end
  else if(busy) wr<=wr==10?0:wr+1'b1;
  if(!playing||busy) begin valid<=0;rd<=0;end
  else if(row_wait) begin
    rd<=rd+1'b1;
    if(rd==3) cache[15:0]<=sram_dq;
    if(rd==7) begin cache[23:16]<=sram_dq[7:0];tag<=tile_row;valid<=1;rd<=0;end
  end else row_data<=cache;
 end
endmodule
