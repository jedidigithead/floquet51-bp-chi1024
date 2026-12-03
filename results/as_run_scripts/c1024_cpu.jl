# Stage C rung chi=1024: the reviewer's script (QESEM_reviewer_script.txt) on CPU, chi list [1024], unchanged evolution;
# after evolution additionally measures ZZ_{d=2} and ZZ_{d=3} with the tracker README pair lists (same state; the
# mag/zzd2/zzd3 16-cycle QASMs have identical gate bodies at 1db844f).
using TensorNetworkQuantumSimulator, JSON3
using NamedGraphs: has_vertex, add_vertex!, has_edge, NamedEdge, add_edge!
using TensorNetworkQuantumSimulator: update
function parse_gate(s::String)
    qs = [parse(Int64, q.match[2:(length(q.match) - 1)]) for q in eachmatch(r"\[(.*?)\]", s)]
    kwarg = match(r"\((.*?)\)", s)
    if !isnothing(kwarg)
        kwarg = eval(Meta.parse(kwarg.match[2:(length(kwarg.match) - 1)]))
    end
    gate_str = isnothing(kwarg) ?  match(r"^[^\ ]+", s).match : match(r"^[^\(]+", s).match
    gate_str = uppercasefirst(gate_str)
    isnothing(kwarg) && return (gate_str, qs)
    return (gate_str, qs, kwarg)
end
function read_qasm_circuit(f::String)
    file = open(f)
    lines = readlines(file)
    close(file)
    n_lines = length(lines)
    gates = []
    for i in 9:n_lines
        line = lines[i]
        if !contains(line, "barrier")
            push!(gates, parse_gate(line))
        end
    end
    return gates
end
function graph_from_circuit(circ)
    g = NamedGraph()
    for gate in circ
        qubits = gate[2]
        if length(qubits) == 2
            v1, v2 = first(qubits), last(qubits)
            !has_vertex(g, v1) && add_vertex!(g, v1)
            !has_vertex(g, v2) && add_vertex!(g, v2)
            !has_edge(g, NamedEdge(v1 => v2)) && add_edge!(g, NamedEdge(v1 => v2))
        end
    end
    return g
end
function main(χ, outdir)
    println("------------")
    println("Bond dimension is $(χ)")
    f = "/home/ubuntu/qat_bench/tracker/data/observable-estimations/circuit-models/floquet_mixed_field_ising/floquet_mixed_field_ising_mag_51qx16c.qasm"
    circ = read_qasm_circuit(f)
    g = graph_from_circuit(circ)
    s = siteinds("S=1/2", g)
    ψ = tensornetworkstate(ComplexF32, v -> "Z+", g, s)
    apply_kwargs = (; maxdim = χ, cutoff = 1e-12, normalize_tensors = true)
    ψ_bpc = update(BeliefPropagationCache(ψ))
    M = sum(expect(ψ_bpc, [("Z", v) for v in vertices(g)])) / length(vertices(g))
    t1 = time()
    ψ_bpc, errs = apply_gates(circ, ψ_bpc; apply_kwargs)
    t2=  time()
    M = sum(expect(ψ_bpc, [("Z", v) for v in vertices(g)])) / length(vertices(g))
    time_taken = t2 - t1
    println("Circuit Simulated, M is $M. Time taken is $time_taken) secs.")
    f = prod(1 .- errs)
    println("Total fidelity is $(f)")
    flush(stdout)
    P = JSON3.read(read("/home/ubuntu/qat_bench/fmfi51_pairs_1db844f.json", String))[:pairs]
    zz(k) = sum(expect(ψ_bpc, [("ZZ", [p[1], p[2]]) for p in P[Symbol(k)]])) / length(P[Symbol(k)])
    z2 = zz(2); z3 = zz(3)
    println("ZZ_d2 is $z2 (n=$(length(P[Symbol(2)]))), ZZ_d3 is $z3 (n=$(length(P[Symbol(3)])))")
    open(joinpath(outdir, "c1024_result.json"), "w") do io
        JSON3.write(io, Dict("chi" => χ, "M" => real(M), "M_imag" => imag(M), "fidelity" => f, "ZZ_d2" => real(z2), "ZZ_d3" => real(z3), "evolution_seconds" => time_taken, "n_gates" => length(circ)))
    end
    flush(stdout)
end
main(1024, ARGS[1])
