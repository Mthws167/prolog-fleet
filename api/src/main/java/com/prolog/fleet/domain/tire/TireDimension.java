package com.prolog.fleet.domain.tire;

import com.prolog.fleet.domain.shared.BusinessRuleException;

import java.math.BigDecimal;

/**
 * Medidas do pneu: largura (mm) x altura (% da largura) x aro (polegadas). Ex.: 295/80 R22.5.
 */
public record TireDimension(int width, int aspectRatio, BigDecimal rim) {

    public TireDimension {
        if (width < 100 || width > 500) {
            throw new BusinessRuleException("INVALID_TIRE_WIDTH", "Largura deve estar entre 100 e 500 mm");
        }
        if (aspectRatio < 20 || aspectRatio > 120) {
            throw new BusinessRuleException("INVALID_TIRE_ASPECT", "Altura deve estar entre 20 e 120 (%)");
        }
        if (rim == null || rim.compareTo(BigDecimal.TEN) < 0 || rim.compareTo(BigDecimal.valueOf(30)) > 0) {
            throw new BusinessRuleException("INVALID_TIRE_RIM", "Aro deve estar entre 10 e 30 polegadas");
        }
        rim = rim.stripTrailingZeros();
        if (rim.scale() > 1) {
            throw new BusinessRuleException("INVALID_TIRE_RIM", "Aro aceita no máximo uma casa decimal");
        }
        if (rim.scale() < 0) {
            rim = rim.setScale(0);
        }
    }

    /** Formato comercial, ex.: 295/80 R22.5. */
    public String format() {
        return width + "/" + aspectRatio + " R" + rim.toPlainString();
    }
}
