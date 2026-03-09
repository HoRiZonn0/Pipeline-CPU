localparam [31:0] PC_RESET_VALUE = 32'h80000000;
localparam [31:0] NOP_INSTRUCTION = 32'h00000013;

localparam [6:0] OPCODE_LOAD = 7'b0000011;
localparam [6:0] OPCODE_OP_IMM = 7'b0010011;
localparam [6:0] OPCODE_AUIPC = 7'b0010111;
localparam [6:0] OPCODE_STORE = 7'b0100011;
localparam [6:0] OPCODE_OP = 7'b0110011;
localparam [6:0] OPCODE_LUI = 7'b0110111;
localparam [6:0] OPCODE_BRANCH = 7'b1100011;
localparam [6:0] OPCODE_JALR = 7'b1100111;
localparam [6:0] OPCODE_JAL = 7'b1101111;

localparam [6:0] FUNCT7_BASE = 7'h00;
localparam [6:0] FUNCT7_SUB_SRA = 7'h20;

localparam [2:0] FUNCT3_EQ = 3'b000;
localparam [2:0] FUNCT3_SLL = 3'b001;
localparam [2:0] FUNCT3_LT = 3'b010;
localparam [2:0] FUNCT3_LTU = 3'b011;
localparam [2:0] FUNCT3_XOR = 3'b100;
localparam [2:0] FUNCT3_GE = 3'b101;
localparam [2:0] FUNCT3_OR = 3'b110;
localparam [2:0] FUNCT3_AND = 3'b111;
localparam [2:0] FUNCT3_NE = 3'b001;
localparam [2:0] FUNCT3_LB = 3'b000;
localparam [2:0] FUNCT3_LH = 3'b001;
localparam [2:0] FUNCT3_LW = 3'b010;
localparam [2:0] FUNCT3_LBU = 3'b100;
localparam [2:0] FUNCT3_LHU = 3'b101;
localparam [2:0] FUNCT3_SB = 3'b000;
localparam [2:0] FUNCT3_SH = 3'b001;
localparam [2:0] FUNCT3_SW = 3'b010;

localparam [2:0] IMM_TYPE_I = 3'b001;
localparam [2:0] IMM_TYPE_B = 3'b010;
localparam [2:0] IMM_TYPE_J = 3'b011;
localparam [2:0] IMM_TYPE_S = 3'b100;
localparam [2:0] IMM_TYPE_U = 3'b101;

localparam [2:0] CMP_EQ = FUNCT3_EQ;
localparam [2:0] CMP_NE = FUNCT3_NE;
localparam [2:0] CMP_LT = 3'b100;
localparam [2:0] CMP_GE = 3'b101;
localparam [2:0] CMP_LTU = 3'b110;
localparam [2:0] CMP_GEU = 3'b111;

localparam [3:0] ALU_ADD = 4'b0001;
localparam [3:0] ALU_SUB = 4'b0010;
localparam [3:0] ALU_AND = 4'b0011;
localparam [3:0] ALU_OR = 4'b0100;
localparam [3:0] ALU_XOR = 4'b0101;
localparam [3:0] ALU_SLL = 4'b0110;
localparam [3:0] ALU_SRL = 4'b0111;
localparam [3:0] ALU_SLT = 4'b1000;
localparam [3:0] ALU_SLTU = 4'b1001;
localparam [3:0] ALU_SRA = 4'b1010;
localparam [3:0] ALU_PC_PLUS_4 = 4'b1011;
localparam [3:0] ALU_B_OUT = 4'b1100;

localparam [1:0] HAZARD_NONE = 2'd0;
localparam [1:0] HAZARD_ALU = 2'd1;
localparam [1:0] HAZARD_LOAD = 2'd2;
localparam [1:0] HAZARD_STORE = 2'd3;

localparam integer RAM_SIZE_BYTES = 256;
localparam integer RAM_ADDR_BITS = $clog2(RAM_SIZE_BYTES);

