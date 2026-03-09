`timescale 1ns / 1ps
`timescale 1ps/1ps

(* CORE_GENERATION_INFO = "clk_gen,clk_wiz_v3_6,{component_name=clk_gen,use_phase_alignment=true,use_min_o_jitter=false,use_max_i_jitter=false,use_dyn_phase_shift=false,use_inclk_switchover=false,use_dyn_reconfig=false,feedback_source=FDBK_AUTO,primtype_sel=MMCM_ADV,num_out_clk=4,clkin1_period=5.000,clkin2_period=10.0,use_power_down=false,use_reset=false,use_locked=false,use_inclk_stopped=false,use_status=false,use_freeze=false,use_clk_valid=false,feedback_type=SINGLE,clock_mgr_type=MANUAL,manual_override=false}" *)
module my_clk_gen (
    // Clock in ports
    input wire clkin1,
    // Clock out ports
    output wire clk_out1,
    output wire clk_out2,
    output wire clk_out3,
    output wire clk_out4,
    output wire clk_out5   // for LED
);


    // Clocking primitive
    //------------------------------------
    // Instantiation of the MMCM primitive
    //    * Unused inputs are tied off
    //    * Unused outputs are labeled unused
    wire [15:0] do_unused;
    wire drdy_unused;
    wire psdone_unused;
    wire locked_unused;
    wire clkfbout;
    wire clkfbout_buf;
    wire clkfboutb_unused;
    wire clkout0;
    wire clkout0b_unused;
    wire clkout1;
    wire clkout1b_unused;
    wire clkout2;
    wire clkout2b_unused;
    wire clkout3;
    wire clkout3b_unused;
    wire clkout4_unused;
    wire clkout5_unused;
    wire clkout6_unused;
    wire clkfbstopped_unused;
    wire clkinstopped_unused;

    MMCME2_ADV #(
        .BANDWIDTH("OPTIMIZED"),
        .CLKOUT4_CASCADE("FALSE"),
        .COMPENSATION("ZHOLD"),
        .STARTUP_WAIT("FALSE"),
        .DIVCLK_DIVIDE(1),
        .CLKFBOUT_MULT_F(10.000),
        .CLKFBOUT_PHASE(0.000),
        .CLKFBOUT_USE_FINE_PS("FALSE"),
        .CLKOUT0_DIVIDE_F(10.000),
        .CLKOUT0_PHASE(0.000),
        .CLKOUT0_DUTY_CYCLE(0.500),
        .CLKOUT0_USE_FINE_PS("FALSE"),
        .CLKOUT1_DIVIDE(20),
        .CLKOUT1_PHASE(0.000),
        .CLKOUT1_DUTY_CYCLE(0.500),
        .CLKOUT1_USE_FINE_PS("FALSE"),
        .CLKOUT2_DIVIDE(40),
        .CLKOUT2_PHASE(0.000),
        .CLKOUT2_DUTY_CYCLE(0.500),
        .CLKOUT2_USE_FINE_PS("FALSE"),
        .CLKOUT3_DIVIDE(100),
        .CLKOUT3_PHASE(0.000),
        .CLKOUT3_DUTY_CYCLE(0.500),
        .CLKOUT3_USE_FINE_PS("FALSE"),
        .CLKIN1_PERIOD(10.000),
        .REF_JITTER1(0.010)
    ) MmcmAdvInst (
        // Output clocks
        .CLKFBOUT(clkfbout),
        .CLKFBOUTB(clkfboutb_unused),
        .CLKOUT0(clkout0),
        .CLKOUT0B(clkout0b_unused),
        .CLKOUT1(clkout1),
        .CLKOUT1B(clkout1b_unused),
        .CLKOUT2(clkout2),
        .CLKOUT2B(clkout2b_unused),
        .CLKOUT3(clkout3),
        .CLKOUT3B(clkout3b_unused),
        .CLKOUT4(clkout4_unused),
        .CLKOUT5(clkout5_unused),
        .CLKOUT6(clkout6_unused),
        // Input clock control
        .CLKFBIN(clkfbout_buf),
        .CLKIN1(clkin1),
        .CLKIN2(1'b0),
        // Tied to always select the primary input clock
        .CLKINSEL(1'b1),
        // Ports for dynamic reconfiguration
        .DADDR(7'h0),
        .DCLK(1'b0),
        .DEN(1'b0),
        .DI(16'h0),
        .DO(do_unused),
        .DRDY(drdy_unused),
        .DWE(1'b0),
        // Ports for dynamic phase shift
        .PSCLK(1'b0),
        .PSEN(1'b0),
        .PSINCDEC(1'b0),
        .PSDONE(psdone_unused),
        // Other control and status signals
        .LOCKED(locked_unused),
        .CLKINSTOPPED(clkinstopped_unused),
        .CLKFBSTOPPED(clkfbstopped_unused),
        .PWRDWN(1'b0),
        .RST(1'b0)
    );

    // Output buffering
    //-----------------------------------
    BUFG ClkfbBuf (
        .O(clkfbout_buf),
        .I(clkfbout)
    );

    BUFG Clkout1Buf (
        .O(clk_out1),
        .I(clkout0)
    );


    BUFG Clkout2Buf (
        .O(clk_out2),
        .I(clkout1)
    );

    BUFG Clkout3Buf (
        .O(clk_out3),
        .I(clkout2)
    );

    BUFG Clkout4Buf (
        .O(clk_out4),
        .I(clkout3)
    );

    reg [31:0] led_counter = 0;
    reg led_clk = 0;
    assign clk_out5 = led_clk;
    always @(posedge clkin1) begin
        if (led_counter == 32'd40000) begin
            led_counter <= 0;
            led_clk <= ~led_clk;
        end else begin
            led_counter <= led_counter + 1;
        end
    end
endmodule
