`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/26/2026 08:47:42 AM
// Design Name: 
// Module Name: tb_cpu
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module tb_cpu;

    // ---------- dossier des tests (donne au lancement : +TEST_DIR=...) ----------
    string test_dir = "tests/";

    // ---------- signaux ----------
    logic  clk = 0;
    logic  rst = 1;
    logic  halt;
    int    cycles = 0;     
    int    cyc    = 0;     
    int    errors = 0;     
    string test;           

    
    CPU_TOP dut (.clk(clk), .rst(rst), .halt(halt));

    
    always #5 clk = ~clk;
    always @(posedge clk)
        if (rst) cycles <= 0;
        else     cycles <= cycles + 1;
    always @(posedge clk)
        if (!rst && halt && cyc == 0) cyc <= cycles + 1;

    // ---------- verifier une valeur ----------
    task automatic check(input string what, input logic [31:0] value, input logic [31:0] expected);
        if (value !== expected) begin
            $display("      FAIL  %s = %h (attendu %h)", what, value, expected);
            errors++;
        end
    endtask

    // ---------- le scenario ----------
    initial begin
        int          fd, r, addr, n;
        logic [31:0] value;
        string       line;

        // 1. lire le nom du test donne au lancement (+TEST=...)
        if (!$value$plusargs("TEST=%s", test)) begin
            test = "t1_simple";
            $display("Pas de +TEST=..., test par defaut : %s", test);
        end
        // dossier des tests : +TEST_DIR=... (sinon "tests/")
        void'($value$plusargs("TEST_DIR=%s", test_dir));

        // 2. charger le programme dans l'IMEM (apres l'initial de l'IMEM)
        #1;
        for (int i = 0; i < 1024; i++)
            dut.u_if.u_imem.mem[i] = 32'h00000013;
        $readmemh({test_dir, test, ".mem"}, dut.u_if.u_imem.mem);

        // 3. reset, puis attendre halt (300 cycles maximum)
        repeat (2) @(posedge clk);
        @(negedge clk);
        rst = 0;
        while (cyc == 0 && cycles < 300)
            @(posedge clk);
        @(posedge clk);
        #1;
        if (cyc == 0) begin
            $display("      FAIL  TIMEOUT : halt jamais arrive");
            errors++;
        end

        // 4. ouvrir le fichier des resultats attendus
        fd = $fopen({test_dir, test, ".exp"}, "r");
        if (fd == 0) begin
            $display("RESULT FAIL %s : fichier .exp introuvable", test);
            $finish;
        end

        // 5. lire chaque ligne et comparer
        while (!$feof(fd)) begin
            if ($fgets(line, fd) == 0) break;

            if ($sscanf(line, "x%d %h", r, value) == 2)                  // ligne "x3 0000002A"
                check($sformatf("x%0d", r), dut.u_id.u_regfile.regs[r], value);

            else if ($sscanf(line, "mem %d %h", addr, value) == 2)       // ligne "mem 8 0000002A"
                check($sformatf("mem[%0d]", addr), dut.u_mem.u_dmem.mem[addr >> 2], value);

            else if ($sscanf(line, "cycles %d", n) == 1) begin           // ligne "cycles 11"
                if (cyc != n) begin
                    $display("      FAIL  cycles = %0d (attendu %0d)", cyc, n);
                    errors++;
                end
            end
            // sinon : commentaire (#) ou ligne vide -> ignoree
        end
        $fclose(fd);

        // 6. le verdict
        if (errors == 0) $display("RESULT PASS %s %0d", test, cyc);
        else             $display("RESULT FAIL %s %0d (%0d erreur(s))", test, cyc, errors);
        $finish;
    end

endmodule
