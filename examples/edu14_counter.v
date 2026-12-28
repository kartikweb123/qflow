module edu14_counter (
    input  wire       clk,
    input  wire       en,
    output reg  [3:0] count
);
    always @(posedge clk) begin
        if (en)
            count <= count + 1'b1;
    end
endmodule
