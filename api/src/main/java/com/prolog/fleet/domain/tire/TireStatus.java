package com.prolog.fleet.domain.tire;

/** Situação do pneu. */
public enum TireStatus {
    /** Aplicado em um veículo. */
    IN_USE,
    /** Em estoque, pronto para ser aplicado. */
    AVAILABLE,
    /** Em análise (ex.: na recapadora). */
    UNDER_ANALYSIS,
    /** Descartado. Estado final. */
    DISCARDED
}
