#!/bin/bash

ORIGEM="/home/augusto/Documentos/Organizar/"
DESTINO="/home/augusto/Dropbox/OrderFile/"

mkdir -p "$DESTINO"

gerar_nome_unico() {
    local destino_dir="$1"
    local nome_original="$2"
    local base="${nome_original%.*}"
    local ext="${nome_original##*.}"
    local i=1
    local novo_nome="$nome_original"

    while [ -e "$destino_dir/$novo_nome" ]; do
        novo_nome="${base}_$i.$ext"
        ((i++))
    done

    echo "$novo_nome"
}

arquivos_movidos=0

# Loop para processar arquivos com maxdepth progressivo (1, 2, 3)
maxdepth=1
while [[ $maxdepth -le 25 ]]; do
    echo "🔍 Buscando arquivos com maxdepth=$maxdepth..."
    
    # Loop interno para processar todos os arquivos do nível atual
    while true; do
        ARQ=$(find "$ORIGEM" -maxdepth $maxdepth -type f \
            \( -iname "*.wma" \
            -o -iname "*.MP3" \) \
            -printf '%s %p\n' | sort -nr | head -n 1 | cut -d' ' -f2-)

        if [[ -n "$ARQ" && -f "$ARQ" ]]; then
            NOME_ARQUIVO=$(basename "$ARQ")
            NOME_UNICO=$(gerar_nome_unico "$DESTINO" "$NOME_ARQUIVO")
            
            mv "$ARQ" "$DESTINO/$NOME_UNICO"
            echo "📁 Arquivo movido (maxdepth=$maxdepth):"
            echo "   Origem: $ARQ"
            echo "   Destino: $DESTINO/$NOME_UNICO"
            arquivos_movidos=$((arquivos_movidos + 1))
        else
            echo "⚠️ Nenhum arquivo encontrado no maxdepth=$maxdepth"
            break
        fi
    done
    
    # Incrementa maxdepth para próxima iteração
    maxdepth=$((maxdepth + 1))
done

echo "✅ Processamento concluído. Total de arquivos movidos: $arquivos_movidos"

